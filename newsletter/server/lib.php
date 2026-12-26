<?php
// Newsletter sign-up: the logic (no output, no globals). The .htaccess
// denies direct access to everything in /nieuwsbrief/ except aanmelden.php.
// PHP 8, standard extensions only (sodium, hash, json; curl when present).
// Explained in README.md.
//
// What it never does: store an IP address, set a cookie, call any service
// except the GitHub API (only to append an encrypted line), or store an
// address that was not confirmed through the link in the mail.
declare(strict_types=1);

final class NbResponse
{
    /** @param array<string,string> $headers */
    public function __construct(
        public int $status,
        public array $headers,
        public string $body,
    ) {}
}

final class Nieuwsbrief
{
    public const LANGS = ['en', 'nl', 'de', 'da', 'fr'];
    public const CONFIRM_DAYS = 7;
    public const MIN_FILL_SECONDS = 3;
    public const MAX_FORM_AGE = 7200;      // a form token lasts two hours
    public const CHALLENGE_TTL = 1200;     // a proof-of-work challenge lasts 20 minutes

    public const MAX_UNSUBSCRIBES = 5;     // stored per address per day
    public const MAX_FILE_BYTES = 700_000; // then a next events file (the API gives no content above 1 MB)
    public const MAX_FILE_PARTS = 50;      // events files per month

    /** @var callable(string,string,string,array<string,string>):bool */
    private $mailer;
    /** @var callable(string,string,array<string,string>,?string):array{0:int,1:string} */
    private $http;
    /** @var callable():int */
    private $clock;
    private string $tmp;

    /**
     * @param array<string,mixed> $cfg   see config.example.php
     * @param array<string,mixed> $texts teksten.json, written by the build
     */
    public function __construct(
        private array $cfg,
        private array $texts,
        ?callable $mailer = null,
        ?callable $http = null,
        ?callable $clock = null,
    ) {
        foreach (['secret', 'from', 'github_token', 'github_repo', 'public_key'] as $k) {
            if (!isset($cfg[$k]) || !is_string($cfg[$k]) || $cfg[$k] === '' || str_contains($cfg[$k], 'FILL-IN')) {
                throw new RuntimeException("config: '$k' is missing");
            }
        }
        if (strlen($cfg['secret']) < 32) {
            throw new RuntimeException("config: 'secret' is too short (32+ characters)");
        }
        $pk = base64_decode($cfg['public_key'], true);
        if ($pk === false || strlen($pk) !== SODIUM_CRYPTO_BOX_PUBLICKEYBYTES) {
            throw new RuntimeException("config: 'public_key' is not a base64 public key");
        }
        $this->mailer = $mailer ?? [self::class, 'phpMail'];
        $this->http = $http ?? [self::class, 'httpRequest'];
        $this->clock = $clock ?? 'time';
        $this->tmp = rtrim((string)($cfg['tmp_dir'] ?? (sys_get_temp_dir() . '/newsletter-private')), '/');
    }

    // ---- Entry point ---------------------------------------------------

    /**
     * @param array<string,mixed> $get
     * @param array<string,mixed> $post
     * @param array<string,mixed> $server
     */
    public function handle(string $method, array $get, array $post, array $server): NbResponse
    {
        $this->cleanTmp();
        $p = array_merge($get, $post);
        $action = $this->str($p, 'a');
        $lang = $this->lang($this->str($p, 'lang'));
        $json = str_contains($this->str($server, 'HTTP_ACCEPT'), 'application/json');
        if ($method === 'GET' && $action === 'challenge') {
            return $this->challenge();
        }
        if ($method === 'POST' && ($action === '' || $action === 'aanmelden')) {
            return $this->subscribe($p, $lang, $json, $this->str($server, 'REMOTE_ADDR'));
        }
        if ($action === 'bevestig' || $action === 'afmelden') {
            return $this->link($method, $action, $p, $lang);
        }
        return $this->page($lang, 404, 'not_found');
    }

    // ---- Proof of work (ALTCHA-style, own implementation) -----------------
    // The server picks a random salt and a secret number n ≤ max, and sends
    // sha256(salt . n) with an HMAC over it. The browser tries 0, 1, 2, …
    // until the hash matches (in a Web Worker): cheap once, costly for a
    // bot that sends thousands. The HMAC means the server keeps no state
    // until the answer comes back; a used challenge is remembered (by its
    // hash, in the temp folder) until it expires, so it works only once.

    public function challenge(): NbResponse
    {
        $now = ($this->clock)();
        $max = max(1000, (int)($this->cfg['pow_max'] ?? 50000));
        $salt = bin2hex(random_bytes(12)) . '.' . ($now + self::CHALLENGE_TTL);
        $n = random_int(0, $max);
        $challenge = hash('sha256', $salt . $n);
        $data = [
            'algorithm' => 'SHA-256',
            'challenge' => $challenge,
            'maxnumber' => $max,
            'salt' => $salt,
            'signature' => $this->sign('pow', $challenge),
            'form_token' => $this->formToken(),
        ];
        return new NbResponse(200, $this->baseHeaders('application/json'), json_encode($data, JSON_THROW_ON_ERROR));
    }

    /** True when the answer is right, signed by us, fresh and not used before. */
    public function checkPow(string $salt, string $challenge, string $number, string $signature): bool
    {
        if (!preg_match('/^[0-9a-f]{24}\.(\d{9,11})$/', $salt, $m) || !ctype_digit($number) || strlen($number) > 9) {
            return false;
        }
        if (!hash_equals($this->sign('pow', $challenge), $signature)) {
            return false;
        }
        if ((int)$m[1] < ($this->clock)() || !hash_equals($challenge, hash('sha256', $salt . $number))) {
            return false;
        }
        $max = max(1000, (int)($this->cfg['pow_max'] ?? 50000));
        if ((int)$number > $max) {
            return false;
        }
        // Only once.
        return $this->claimOnce('pow-' . hash('sha256', $challenge), (int)$m[1]);
    }

    // ---- Form token (minimum fill time) ---------------------------------

    public function formToken(?int $at = null): string
    {
        $at ??= ($this->clock)();
        return $at . '.' . $this->sign('form', (string)$at);
    }

    /** 'ok', 'fast' (sent too soon) or 'bad' (missing, forged or too old). */
    public function checkFormToken(string $token): string
    {
        if (!preg_match('/^(\d{9,11})\.([0-9a-f]{64})$/', $token, $m)) {
            return 'bad';
        }
        if (!hash_equals($this->sign('form', $m[1]), $m[2])) {
            return 'bad';
        }
        $age = ($this->clock)() - (int)$m[1];
        if ($age < self::MIN_FILL_SECONDS) {
            return 'fast';
        }
        return $age > self::MAX_FORM_AGE ? 'bad' : 'ok';
    }

    // ---- Sign-up ----------------------------------------------------------

    /** @param array<string,mixed> $p */
    private function subscribe(array $p, string $lang, bool $json, string $ip): NbResponse
    {
        $email = self::normalEmail($this->str($p, 'email'));
        // Honeypot: a field people never see. A bot that fills it gets the
        // normal answer, so it learns nothing.
        if ($this->str($p, 'website') !== '') {
            return $this->answer($lang, $json, 200, 'check_inbox', true);
        }
        if ($email === null) {
            return $this->answer($lang, $json, 422, 'invalid_email', false, 'email');
        }
        $tok = $this->checkFormToken($this->str($p, 'form_token'));
        $pow = $this->str($p, 'pow_challenge') !== '' && $this->checkPow(
            $this->str($p, 'pow_salt'), $this->str($p, 'pow_challenge'),
            $this->str($p, 'pow_number'), $this->str($p, 'pow_signature'));
        if ($json && !$pow) {
            // The script always solves the challenge first; without a valid
            // answer, try again (a new challenge).
            return $this->answer($lang, true, 409, 'try_again', false);
        }
        if ($tok !== 'ok') {
            if ($json) {
                return $this->answer($lang, true, 409, 'try_again', false);
            }
            // Without JavaScript the static page has no signed time: show a
            // small page with the address filled in and one more button.
            return $this->confirmForm($lang, $email);
        }
        // Rate limits: per IP (only a keyed, hourly hash; never the IP),
        // per address and for all mails together. Without the proof of
        // work the IP limit is lower.
        $hour = intdiv(($this->clock)(), 3600);
        $ipKey = 'ip-' . $this->sign('ip', self::ipBlock($ip) . '|' . $hour);
        $ipLimit = $pow ? (int)($this->cfg['limit_ip'] ?? 10) : (int)($this->cfg['limit_ip_nojs'] ?? 3);
        if ($this->count($ipKey, 3600) > $ipLimit) {
            return $this->answer($lang, $json, 429, 'too_many', false);
        }
        $day = intdiv(($this->clock)(), 86400);
        // The totals first, and the same for every address: say honestly
        // that no mail went out.
        $hourKey = 'all-' . $hour;
        $dayKey = 'day-' . $day;
        $hourLimit = (int)($this->cfg['limit_global'] ?? 60);
        $dayLimit = (int)($this->cfg['limit_global_day'] ?? 100);
        if ($this->peek($hourKey) >= $hourLimit || $this->peek($dayKey) >= $dayLimit) {
            return $this->answer($lang, $json, 503, 'mail_failed', false);
        }
        // name+anything@ reaches the same mailbox as name@.
        $mailbox = preg_replace('/(?<=.)\+[^@]*@/', '@', $email, 1);
        $mailKey = 'mail-' . $this->sign('mail', $mailbox . '|' . $day);
        if ($this->count($mailKey, 86400) > (int)($this->cfg['limit_address'] ?? 2)) {
            // Same answer as success: nobody can test which addresses
            // signed up, and no address gets flooded.
            return $this->answer($lang, $json, 200, 'check_inbox', true);
        }
        if ($this->count($hourKey, 3600) > $hourLimit || $this->count($dayKey, 86400) > $dayLimit) {
            return $this->answer($lang, $json, 503, 'mail_failed', false);
        }
        if (!$this->sendConfirmation($email, $lang)) {
            return $this->answer($lang, $json, 503, 'mail_failed', false);
        }
        return $this->answer($lang, $json, 200, 'check_inbox', true);
    }

    private function sendConfirmation(string $email, string $lang): bool
    {
        $t = $this->t($lang);
        $confirm = $this->confirmUrl($email, $lang, ($this->clock)());
        // No unsubscribe link or List-Unsubscribe header here: there is
        // nothing to unsubscribe from yet, and using it would store the
        // address of someone who never confirmed.
        $body = strtr((string)$t['mail_body'], [
            '{confirm}' => $confirm, '{days}' => (string)self::CONFIRM_DAYS, '{home}' => $this->home($lang),
        ]);
        return ($this->mailer)($email, (string)$t['mail_subject'], self::wrapBody($body), $this->mailHeaders());
    }

    /** @return array<string,string> */
    private function mailHeaders(): array
    {
        return [
            'From' => (string)$this->cfg['from'],
            'MIME-Version' => '1.0',
            'Content-Type' => 'text/plain; charset=UTF-8',
            'Content-Transfer-Encoding' => '8bit',
            'Auto-Submitted' => 'auto-generated',
        ];
    }

    // ---- Signed links ---------------------------------------------------

    public function confirmUrl(string $email, string $lang, int $at): string
    {
        $e = $this->linkEmail($email);
        return $this->endpoint($lang) . '?' . http_build_query([
            'a' => 'bevestig', 'lang' => $lang, 'e' => $e, 't' => (string)$at,
            's' => $this->sign('confirm', "$email|$lang|$at"),
        ]);
    }

    public function unsubscribeUrl(string $email, string $lang): string
    {
        return $this->endpoint($lang) . '?' . http_build_query([
            'a' => 'afmelden', 'lang' => $lang, 'e' => $this->linkEmail($email),
            's' => $this->sign('unsubscribe', $email),
        ]);
    }

    /** @param array<string,mixed> $p */
    private function link(string $method, string $action, array $p, string $lang): NbResponse
    {
        $email = self::normalEmail((string)$this->linkEmailOpen($this->str($p, 'e')));
        $sig = $this->str($p, 's');
        if ($email === null) {
            return $this->page($lang, 400, 'link_bad');
        }
        if ($action === 'bevestig') {
            $at = $this->str($p, 't');
            if (!ctype_digit($at) || !hash_equals($this->sign('confirm', "$email|$lang|$at"), $sig)) {
                return $this->page($lang, 400, 'link_bad');
            }
            if (($this->clock)() - (int)$at > self::CONFIRM_DAYS * 86400) {
                return $this->page($lang, 410, 'link_old');
            }
        } elseif (!hash_equals($this->sign('unsubscribe', $email), $sig)) {
            return $this->page($lang, 400, 'link_bad');
        }
        // A GET only shows a button: mail scanners open links, and they
        // must not sign anyone up or off. RFC 8058 one-click unsubscribe is
        // a POST to the same address.
        if ($method !== 'POST') {
            return $this->linkForm($lang, $action, $p);
        }
        if ($action === 'bevestig') {
            $once = 'confirmed-' . hash('sha256', $sig);
            if (is_file($this->tmp . '/' . $once)) {
                return $this->page($lang, 200, 'confirmed');
            }
            if (!$this->store($email, $lang, 'subscribe')) {
                return $this->page($lang, 503, 'store_failed');
            }
            $this->claimOnce($once, (int)$this->str($p, 't') + self::CONFIRM_DAYS * 86400);
            return $this->page($lang, 200, 'confirmed');
        }
        // An unsubscribe link keeps working for ever, so the same link could
        // add lines without end. Only stored ones count: a retry after an
        // error is always possible.
        $unsubKey = 'unsub-' . $this->sign('unsub', $email . '|' . intdiv(($this->clock)(), 86400));
        if ($this->peek($unsubKey) >= self::MAX_UNSUBSCRIBES) {
            return $this->page($lang, 429, 'too_many');
        }
        if (!$this->store($email, $lang, 'unsubscribe')) {
            return $this->page($lang, 503, 'store_failed');
        }
        $this->count($unsubKey, 86400);
        return $this->page($lang, 200, 'unsubscribed');
    }

    // ---- The address in a link: encrypted (privacy by
    // design). Links end up in the web server's
    // access log; with this, the log holds no readable address. The value
    // of 'e' is "1." + base64url(nonce . secretbox(email)), with a key and
    // a nonce derived from 'secret' (the nonce from the address, so a link
    // is the same every time; that only shows what the link itself already
    // shows: two links are for the same address). A script that
    // sends the newsletter must make the same value. Links in an older form
    // (base64url of the plain address) are accepted too; they need the same
    // signature.

    public function linkEmail(string $email): string
    {
        $secret = (string)$this->cfg['secret'];
        $key = hash('sha256', "nb-link\0" . $secret, true);
        $nonce = substr(hash_hmac('sha256', "nb-link-nonce\0" . $email, $secret, true), 0, SODIUM_CRYPTO_SECRETBOX_NONCEBYTES);
        return '1.' . self::b64url($nonce . sodium_crypto_secretbox($email, $nonce, $key));
    }

    public function linkEmailOpen(string $e): string|false
    {
        if (!str_starts_with($e, '1.')) {
            return self::unb64url($e); // the old form
        }
        $raw = self::unb64url(substr($e, 2));
        if ($raw === false || strlen($raw) < SODIUM_CRYPTO_SECRETBOX_NONCEBYTES + SODIUM_CRYPTO_SECRETBOX_MACBYTES) {
            return false;
        }
        $key = hash('sha256', "nb-link\0" . (string)$this->cfg['secret'], true);
        $nonce = substr($raw, 0, SODIUM_CRYPTO_SECRETBOX_NONCEBYTES);
        return sodium_crypto_secretbox_open(substr($raw, SODIUM_CRYPTO_SECRETBOX_NONCEBYTES), $nonce, $key);
    }

    // ---- Storage: one encrypted line per event in a private GitHub repo ---

    public function store(string $email, string $lang, string $event): bool
    {
        $now = ($this->clock)();
        $record = [
            'email' => $email, 'lang' => $lang, 'event' => $event,
            'ts' => gmdate('Y-m-d\TH:i:s\Z', $now),
            'unsubscribe' => $this->unsubscribeUrl($email, $lang),
        ];
        $plain = json_encode($record, JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
        $line = base64_encode(sodium_crypto_box_seal($plain, base64_decode((string)$this->cfg['public_key'], true)));
        $path = strtr((string)($this->cfg['github_path'] ?? 'events/{year}-{month}.txt'), [
            '{year}' => gmdate('Y', $now), '{month}' => gmdate('m', $now),
        ]);
        $repo = (string)$this->cfg['github_repo'];
        if (!preg_match('#^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$#', $repo) || !preg_match('#^[A-Za-z0-9_./-]+$#', $path) || str_contains($path, '..')) {
            error_log('newsletter: github_repo or github_path is not valid');
            return false;
        }
        $base = 'https://api.github.com/repos/' . $repo . '/contents/';
        $url = $base . $path;
        $part = 1;
        $branch = (string)($this->cfg['github_branch'] ?? '');
        $headers = [
            'Authorization' => 'Bearer ' . $this->cfg['github_token'],
            'Accept' => 'application/vnd.github+json',
            'X-GitHub-Api-Version' => '2022-11-28',
            'User-Agent' => 'newsletter-signup',
        ];
        for ($try = 0; $try < 5; $try++) {
            [$code, $resp] = ($this->http)('GET', $url . ($branch !== '' ? '?ref=' . rawurlencode($branch) : ''), $headers, null);
            $old = '';
            $sha = null;
            if ($code === 200) {
                $d = json_decode($resp, true);
                if (!is_array($d) || !isset($d['sha'])) {
                    error_log('newsletter: GitHub GET gave no sha');
                    return false;
                }
                $size = (int)($d['size'] ?? 0);
                if ($size > self::MAX_FILE_BYTES || (($d['encoding'] ?? '') !== 'base64' && $size > 0)) {
                    // Full: go on in 2026-12_2.txt, 2026-12_3.txt, …
                    if (++$part > self::MAX_FILE_PARTS) {
                        error_log('newsletter: all events files of this month are full');
                        return false;
                    }
                    $url = $base . preg_replace('/(\.[A-Za-z0-9]+)?$/', '_' . $part . '$1', $path, 1);
                    $try--; // not a failed attempt
                    continue;
                }
                $old = (string)base64_decode(str_replace("\n", '', (string)($d['content'] ?? '')));
                $sha = (string)$d['sha'];
            } elseif ($code !== 404) {
                error_log("newsletter: GitHub GET answered $code");
                return false;
            }
            if ($old !== '' && !str_ends_with($old, "\n")) {
                $old .= "\n";
            }
            $put = ['message' => 'Newsletter: event', 'content' => base64_encode($old . $line . "\n")];
            if ($sha !== null) {
                $put['sha'] = $sha;
            }
            if ($branch !== '') {
                $put['branch'] = $branch;
            }
            [$code] = ($this->http)('PUT', $url, $headers, json_encode($put, JSON_THROW_ON_ERROR));
            if ($code === 200 || $code === 201) {
                return true;
            }
            // 409: someone else wrote first (sha changed). 422: the file was
            // created in the meantime. Read again and retry.
            if ($code !== 409 && $code !== 422) {
                error_log("newsletter: GitHub PUT answered $code");
                return false;
            }
            if ($this->cfg['retry_sleep'] ?? true) {
                usleep(random_int(100_000, 400_000) * ($try + 1));
            }
        }
        error_log('newsletter: GitHub PUT kept conflicting');
        return false;
    }

    // ---- Temp files: rate limits and "only once" marks -----------------
    // Names are keyed hashes; contents are counters or empty. Nothing in
    // them leads back to a person. Old files are removed on every request.

    private function ensureTmp(): bool
    {
        return is_dir($this->tmp) || @mkdir($this->tmp, 0700, true) || is_dir($this->tmp);
    }

    /** Adds one to a counter that lives [ttl] seconds; returns the new count. */
    private function count(string $key, int $ttl): int
    {
        if (!$this->ensureTmp()) {
            return 0; // no temp folder: no limit rather than no sign-ups
        }
        $f = $this->tmp . '/' . $key;
        $h = @fopen($f, 'c+');
        if ($h === false) {
            return 0;
        }
        flock($h, LOCK_EX);
        $n = (int)stream_get_contents($h) + 1;
        ftruncate($h, 0);
        rewind($h);
        fwrite($h, (string)$n);
        fflush($h);
        flock($h, LOCK_UN);
        fclose($h);
        @touch($f, ($this->clock)() + $ttl); // mtime = when it may go
        return $n;
    }

    /** The value of a counter, without adding to it. */
    private function peek(string $key): int
    {
        $h = @fopen($this->tmp . '/' . $key, 'r');
        if ($h === false) {
            return 0;
        }
        flock($h, LOCK_SH);
        $n = (int)stream_get_contents($h);
        fclose($h);
        return $n;
    }

    /** True the first time for [key]; the mark is kept until [until]. */
    private function claimOnce(string $key, int $until): bool
    {
        if (!$this->ensureTmp()) {
            return true;
        }
        $f = $this->tmp . '/' . $key;
        $h = @fopen($f, 'x');
        if ($h === false) {
            return !is_file($f);
        }
        fclose($h);
        @touch($f, $until);
        return true;
    }

    private function cleanTmp(): void
    {
        if (!is_dir($this->tmp)) {
            return;
        }
        $now = ($this->clock)();
        foreach (glob($this->tmp . '/*') ?: [] as $f) {
            $m = @filemtime($f);
            if ($m !== false && $m < $now) {
                @unlink($f);
            }
        }
    }

    // ---- Answers ----------------------------------------------------------

    private function answer(string $lang, bool $json, int $status, string $key, bool $ok, string $field = ''): NbResponse
    {
        $t = $this->t($lang);
        if ($json) {
            $data = ['ok' => $ok, 'message' => (string)($t[$key] ?? $key)];
            if ($field !== '') {
                $data['field'] = $field;
            }
            return new NbResponse($status, $this->baseHeaders('application/json'), json_encode($data, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE));
        }
        return $this->page($lang, $status, $key);
    }

    private function page(string $lang, int $status, string $key, string $extra = ''): NbResponse
    {
        $t = $this->t($lang);
        $title = (string)($t[$key . '_title'] ?? $t['title']);
        $text = (string)($t[$key] ?? '');
        $body = '<h1>' . self::h($title) . '</h1>' . ($text !== '' ? '<p>' . self::h($text) . '</p>' : '') . $extra;
        return new NbResponse($status, $this->baseHeaders('text/html'), $this->html($lang, $title, $body));
    }

    private function confirmForm(string $lang, string $email): NbResponse
    {
        $t = $this->t($lang);
        $form = '<form class="nb-form" method="post" action="' . self::h($this->path()) . '">'
            . '<input type="hidden" name="lang" value="' . self::h($lang) . '">'
            . '<input type="hidden" name="form_token" value="' . self::h($this->formToken()) . '">'
            . '<input type="hidden" name="email" value="' . self::h($email) . '">'
            . '<div class="nb-hp" aria-hidden="true"><label>Website <input type="text" name="website" tabindex="-1" autocomplete="off"></label></div>'
            . '<p class="nb-address">' . self::h($email) . '</p>'
            . '<p class="nb-consent">' . self::h((string)$t['consent']) . '</p>'
            . '<button class="btn" type="submit">' . self::h((string)$t['button']) . '</button></form>';
        return $this->page($lang, 200, 'one_more', $form);
    }

    /** @param array<string,mixed> $p */
    private function linkForm(string $lang, string $action, array $p): NbResponse
    {
        $t = $this->t($lang);
        $fields = '';
        foreach (['a', 'lang', 'e', 't', 's'] as $k) {
            if ($this->str($p, $k) !== '') {
                $fields .= '<input type="hidden" name="' . $k . '" value="' . self::h($this->str($p, $k)) . '">';
            }
        }
        $key = $action === 'bevestig' ? 'confirm_ask' : 'unsubscribe_ask';
        $form = '<form method="post" action="' . self::h($this->path()) . '">' . $fields
            . '<button class="btn" type="submit">' . self::h((string)$t[$key . '_button']) . '</button></form>';
        return $this->page($lang, 200, $key, $form);
    }

    private function html(string $lang, string $title, string $body): string
    {
        $t = $this->t($lang);
        $css = '/assets/site.css?v=' . rawurlencode((string)($this->texts['css'] ?? ''));
        return "<!doctype html>\n<html lang=\"" . self::h($lang) . "\">\n<head>\n<meta charset=\"utf-8\">\n"
            . "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
            . "<meta name=\"robots\" content=\"noindex\">\n"
            . '<title>' . self::h($title . (($this->texts['site'] ?? '') !== '' ? ' · ' . $this->texts['site'] : '')) . "</title>\n"
            . '<link rel="stylesheet" href="' . self::h($css) . "\">\n</head>\n<body>\n"
            . '<main id="main" class="section nb-page"><div class="wrap">' . $body
            . '<p class="nb-back"><a href="' . self::h($this->home($lang)) . '">' . self::h((string)$t['back']) . "</a></p>"
            . "</div></main>\n</body>\n</html>\n";
    }

    /** @return array<string,string> */
    private function baseHeaders(string $type): array
    {
        return [
            'Content-Type' => $type . '; charset=utf-8',
            'Cache-Control' => 'no-store',
            'X-Robots-Tag' => 'noindex',
        ];
    }

    // ---- Small helpers --------------------------------------------------

    private function sign(string $purpose, string $data): string
    {
        return hash_hmac('sha256', $purpose . "\0" . $data, (string)$this->cfg['secret']);
    }

    /** @return array<string,mixed> */
    private function t(string $lang): array
    {
        $all = $this->texts['langs'] ?? [];
        return (array)($all[$lang] ?? $all['en'] ?? []);
    }

    private function lang(string $l): string
    {
        return in_array($l, self::LANGS, true) ? $l : 'en';
    }

    private function home(string $lang): string
    {
        return (string)($this->texts['home'][$lang] ?? '/');
    }

    private function path(): string
    {
        return '/nieuwsbrief/aanmelden.php';
    }

    private function endpoint(string $lang): string
    {
        $base = rtrim((string)($this->texts['base'][$lang] ?? ''), '/');
        return $base . $this->path();
    }

    /** @param array<string,mixed> $a */
    private function str(array $a, string $k): string
    {
        $v = $a[$k] ?? '';
        return is_string($v) ? trim($v) : '';
    }

    public static function normalEmail(string $e): ?string
    {
        $e = strtolower(trim($e));
        if ($e === '' || strlen($e) > 254 || preg_match('/[\r\n\s,;<>"]/', $e)) {
            return null;
        }
        // "=?" starts an encoded word (RFC 2047): valid in an address by the
        // letter, but mail software decodes it into another address.
        if (str_contains($e, '=?')) {
            return null;
        }
        return filter_var($e, FILTER_VALIDATE_EMAIL) === false ? null : $e;
    }

    /** What the limit per connection counts: an IPv4 address, or the /64 of
     *  an IPv6 address (one connection has at least that many addresses). */
    public static function ipBlock(string $ip): string
    {
        $raw = @inet_pton($ip);
        if ($raw === false || strlen($raw) !== 16) {
            return $ip;
        }
        if (str_starts_with($raw, str_repeat("\0", 10) . "\xff\xff")) {
            return (string)inet_ntop(substr($raw, 12)); // IPv4 written as IPv6
        }
        return bin2hex(substr($raw, 0, 8)) . '/64';
    }

    public static function b64url(string $s): string
    {
        return rtrim(strtr(base64_encode($s), '+/', '-_'), '=');
    }

    public static function unb64url(string $s): string|false
    {
        if (!preg_match('/^[A-Za-z0-9_-]*$/', $s)) {
            return false;
        }
        return base64_decode(strtr($s, '-_', '+/'), true);
    }

    public static function h(string $s): string
    {
        return htmlspecialchars($s, ENT_QUOTES | ENT_HTML5, 'UTF-8');
    }

    private static function wrapBody(string $body): string
    {
        // Mail lines: CRLF is added by mail(); keep URLs whole.
        return str_replace(["\r\n", "\r"], "\n", $body);
    }

    /** @param array<string,string> $headers */
    public static function phpMail(string $to, string $subject, string $body, array $headers): bool
    {
        $envelope = '';
        if (preg_match('/<([^<>\s]+@[^<>\s]+)>|^([^<>\s]+@[^<>\s]+)$/', $headers['From'] ?? '', $m)) {
            $envelope = '-f' . ($m[1] !== '' ? $m[1] : $m[2]);
        }
        $subject = function_exists('mb_encode_mimeheader')
            ? mb_encode_mimeheader($subject, 'UTF-8', 'Q')
            : '=?UTF-8?B?' . base64_encode($subject) . '?=';
        return mail($to, $subject, $body, $headers, $envelope);
    }

    /**
     * @param array<string,string> $headers
     * @return array{0:int,1:string}
     */
    public static function httpRequest(string $method, string $url, array $headers, ?string $body): array
    {
        $lines = [];
        foreach ($headers as $k => $v) {
            $lines[] = "$k: $v";
        }
        if ($body !== null) {
            $lines[] = 'Content-Type: application/json';
        }
        if (function_exists('curl_init')) {
            $c = curl_init($url);
            curl_setopt_array($c, [
                CURLOPT_CUSTOMREQUEST => $method, CURLOPT_HTTPHEADER => $lines,
                CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 15,
                CURLOPT_PROTOCOLS => CURLPROTO_HTTPS,
            ]);
            if ($body !== null) {
                curl_setopt($c, CURLOPT_POSTFIELDS, $body);
            }
            $resp = curl_exec($c);
            $code = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE);
            return [$resp === false ? 0 : $code, $resp === false ? '' : (string)$resp];
        }
        $ctx = stream_context_create(['http' => [
            'method' => $method, 'header' => implode("\r\n", $lines),
            'content' => $body ?? '', 'timeout' => 15, 'ignore_errors' => true,
        ]]);
        $resp = @file_get_contents($url, false, $ctx);
        $code = 0;
        $got = function_exists('http_get_last_response_headers')
            ? (http_get_last_response_headers() ?? []) : ($http_response_header ?? []);
        foreach ($got as $h) {
            if (preg_match('#^HTTP/\S+\s+(\d{3})#', $h, $m)) {
                $code = (int)$m[1];
            }
        }
        return [$code, $resp === false ? '' : $resp];
    }
}
