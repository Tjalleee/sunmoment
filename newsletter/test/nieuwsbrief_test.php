<?php
// Tests for server/lib.php: plain PHP, no framework.
//   php test/nieuwsbrief_test.php [teksten.json]
// Without an argument the words come from server/teksten.example.json.
// Nothing leaves this machine: mail and GitHub are fakes.
declare(strict_types=1);

require __DIR__ . '/../server/lib.php';

$failures = 0;
$checks = 0;
function ok(bool $cond, string $what): void
{
    global $failures, $checks;
    $checks++;
    if (!$cond) {
        $failures++;
        fwrite(STDERR, "FAIL: $what\n");
    }
}

// ---- Words -------------------------------------------------------------
$texts = json_decode((string)file_get_contents($argv[1] ?? __DIR__ . '/../server/teksten.example.json'),
    true, 512, JSON_THROW_ON_ERROR);
foreach (Nieuwsbrief::LANGS as $l) {
    foreach (['check_inbox', 'confirmed', 'mail_subject', 'mail_body', 'consent', 'button', 'back',
              'confirm_ask_button', 'unsubscribe_ask_button', 'one_more', 'link_old', 'store_failed'] as $k) {
        ok(isset($texts['langs'][$l][$k]) && $texts['langs'][$l][$k] !== '', "text $l.$k");
    }
    foreach (['{confirm}', '{days}', '{home}'] as $ph) {
        ok(str_contains($texts['langs'][$l]['mail_body'], $ph), "mail_body $l has $ph");
    }
}

// ---- Fakes ---------------------------------------------------------------
$kp = sodium_crypto_box_keypair();
$tmp = sys_get_temp_dir() . '/nb-test-' . bin2hex(random_bytes(4));
$cfg = [
    'secret' => str_repeat('k', 40), 'from' => 'Example <noreply@example.invalid>',
    'github_token' => 'test-token', 'github_repo' => 'owner/repo',
    'github_path' => 'events/{year}-{month}.txt',
    'public_key' => base64_encode(sodium_crypto_box_publickey($kp)),
    'tmp_dir' => $tmp, 'retry_sleep' => false, 'pow_max' => 2000,
];
$now = 1_800_000_000;
$clock = function () use (&$now): int { return $now; };
$mails = [];
$mailer = function (string $to, string $subject, string $body, array $headers) use (&$mails): bool {
    $mails[] = compact('to', 'subject', 'body', 'headers');
    return true;
};
$repo = [];          // path => [content, sha]
$forced = [];        // codes to answer PUT with first
$requests = [];
$http = function (string $method, string $url, array $headers, ?string $body) use (&$repo, &$forced, &$requests): array {
    $requests[] = [$method, $url, $headers, $body];
    $path = preg_replace('#^https://api\.github\.com/repos/owner/repo/contents/([^?]+).*$#', '$1', $url);
    if ($method === 'GET') {
        if (!isset($repo[$path])) {
            return [404, '{"message":"Not Found"}'];
        }
        return [200, json_encode(['sha' => $repo[$path][1], 'encoding' => 'base64', 'size' => strlen($repo[$path][0]),
            'content' => chunk_split(base64_encode($repo[$path][0]), 60, "\n")])];
    }
    if ($forced) {
        $code = array_shift($forced);
        if ($code === 409 && isset($repo[$path])) {   // someone else wrote in between
            $repo[$path] = [$repo[$path][0] . "OTHER\n", sha1($repo[$path][0] . 'x')];
        }
        return [$code, '{}'];
    }
    $d = json_decode((string)$body, true);
    if (isset($repo[$path]) && ($d['sha'] ?? null) !== $repo[$path][1]) {
        return [409, '{}'];
    }
    $content = base64_decode($d['content']);
    $repo[$path] = [$content, sha1($content)];
    return [isset($d['sha']) ? 200 : 201, '{}'];
};
$nb = new Nieuwsbrief($cfg, $texts, $mailer, $http, $clock);

function solve(array $c): string
{
    for ($n = 0; $n <= $c['maxnumber']; $n++) {
        if (hash('sha256', $c['salt'] . $n) === $c['challenge']) {
            return (string)$n;
        }
    }
    return '-1';
}
function decrypt_lines(string $content, string $kp): array
{
    $out = [];
    foreach (array_filter(explode("\n", $content)) as $line) {
        $plain = sodium_crypto_box_seal_open((string)base64_decode($line), $kp);
        if ($plain !== false) {
            $out[] = json_decode($plain, true);
        }
    }
    return $out;
}
function query(string $url): array
{
    parse_str((string)parse_url($url, PHP_URL_QUERY), $q);
    return $q;
}
$json = ['HTTP_ACCEPT' => 'application/json', 'REMOTE_ADDR' => '192.0.2.10'];
$plain = ['HTTP_ACCEPT' => 'text/html', 'REMOTE_ADDR' => '192.0.2.20'];

// ---- Config ----------------------------------------------------------------
foreach (['secret', 'public_key', 'github_token'] as $k) {
    $bad = $cfg;
    $bad[$k] = $k === 'secret' ? 'short' : 'FILL-IN-x';
    try {
        new Nieuwsbrief($bad, $texts, $mailer, $http, $clock);
        ok(false, "config without a real $k is refused");
    } catch (RuntimeException) {
        ok(true, "config without a real $k is refused");
    }
}
$example = require __DIR__ . '/../server/config.example.php';
try {
    new Nieuwsbrief($example, $texts, $mailer, $http, $clock);
    ok(false, 'config.example.php is refused as it is');
} catch (RuntimeException) {
    ok(true, 'config.example.php is refused as it is');
}

// ---- Proof of work and form token ----------------------------------------
$r = $nb->handle('GET', ['a' => 'challenge'], [], $json);
$c = json_decode($r->body, true);
ok($r->status === 200 && $c['algorithm'] === 'SHA-256' && $r->headers['Cache-Control'] === 'no-store', 'challenge');
$n = solve($c);
ok($n !== '-1', 'challenge has a solution');
ok(!$nb->checkPow($c['salt'], $c['challenge'], $n, str_repeat('0', 64)), 'forged signature fails');
ok(!$nb->checkPow($c['salt'], $c['challenge'], (string)((int)$n + 1), $c['signature']), 'wrong number fails');
$now += Nieuwsbrief::CHALLENGE_TTL + 1;
ok(!$nb->checkPow($c['salt'], $c['challenge'], $n, $c['signature']), 'expired challenge fails');
$now -= Nieuwsbrief::CHALLENGE_TTL + 1;
ok($nb->checkPow($c['salt'], $c['challenge'], $n, $c['signature']), 'right answer passes');
ok(!$nb->checkPow($c['salt'], $c['challenge'], $n, $c['signature']), 'an answer works only once');

$tok = $nb->formToken();
ok($nb->checkFormToken($tok) === 'fast', 'token used at once is too fast');
$now += 5;
ok($nb->checkFormToken($tok) === 'ok', 'token after 5 s is fine');
ok($nb->checkFormToken(substr($tok, 0, -1) . 'x') === 'bad', 'forged token');
ok($nb->checkFormToken('') === 'bad', 'no token');
$now += Nieuwsbrief::MAX_FORM_AGE;
ok($nb->checkFormToken($tok) === 'bad', 'old token');

// ---- Sign-up with JavaScript -----------------------------------------------
function js_signup(Nieuwsbrief $nb, string $email, string $lang, array $server, int &$now, array $extra = []): NbResponse
{
    $c = json_decode($nb->handle('GET', ['a' => 'challenge'], [], $server)->body, true);
    $now += 4;
    return $nb->handle('POST', [], $extra + [
        'email' => $email, 'lang' => $lang, 'website' => '', 'form_token' => $c['form_token'],
        'pow_salt' => $c['salt'], 'pow_challenge' => $c['challenge'],
        'pow_number' => solve($c), 'pow_signature' => $c['signature'],
    ], $server);
}
$mails = [];
$r = js_signup($nb, ' Iemand@Example.org ', 'nl', $json, $now);
$d = json_decode($r->body, true);
ok($r->status === 200 && $d['ok'] === true, 'sign-up with JS: ok');
ok($d['message'] === $texts['langs']['nl']['check_inbox'], 'answer in Dutch');
ok(count($mails) === 1 && $mails[0]['to'] === 'iemand@example.org', 'one mail, to the normalised address');
$m = $mails[0];
ok($m['subject'] === $texts['langs']['nl']['mail_subject'], 'Dutch subject');
ok($m['headers']['From'] === $cfg['from'], 'From from the config');
preg_match('#https://nl\.example\.org/nieuwsbrief/aanmelden\.php\?a=bevestig[^\s]+#', $m['body'], $mm);
ok(isset($mm[0]), 'mail has the confirm link');
$confirm = query($mm[0] ?? '');
$unsubUrl = $nb->unsubscribeUrl('iemand@example.org', 'nl'); // as in every newsletter
$unsub = query($unsubUrl);
ok($repo === [] && $requests === [], 'nothing stored before confirmation');
// The address in the links is encrypted: no plain or base64 address in the URL, the same value every time.
foreach ([$mm[0] ?? '', $unsubUrl] as $link) {
    ok(!str_contains($link, 'iemand') && !str_contains($link, Nieuwsbrief::b64url('iemand@example.org'))
       && !str_contains($link, base64_encode('iemand@example.org')), 'link holds no readable address');
}
ok(str_starts_with($confirm['e'] ?? '', '1.') && ($confirm['e'] ?? '') === ($unsub['e'] ?? 'x'), 'e is encrypted and stable');
ok($nb->linkEmailOpen($confirm['e'] ?? '') === 'iemand@example.org', 'e opens with the secret');
$other = new Nieuwsbrief(['secret' => str_repeat('z', 40)] + $cfg, $texts);
ok($other->linkEmailOpen($confirm['e'] ?? '') === false, 'not with another secret');
$tampered = $unsub;
$tampered['e'] = substr($unsub['e'], 0, -2) . (str_ends_with($unsub['e'], 'AA') ? 'BB' : 'AA');
ok($nb->handle('POST', [], $tampered, $plain)->status === 400, 'a changed e is refused');

$mails = [];
$r = js_signup($nb, 'bot@example.org', 'en', $json, $now, ['website' => 'http://spam']);
ok($r->status === 200 && $mails === [], 'honeypot: same answer, no mail');
$r = js_signup($nb, 'not an address', 'en', $json, $now);
ok($r->status === 422 && json_decode($r->body, true)['field'] === 'email', 'invalid address');
$r = js_signup($nb, "a@example.org\r\nBcc: x@example.org", 'en', $json, $now);
ok($r->status === 422 && $mails === [], 'header injection refused');
foreach (['=?utf-8?q?caf=c3=a9?=@example.org', '=?utf-8?q?x=40example.net=2c?=@example.org'] as $enc) {
    ok(Nieuwsbrief::normalEmail($enc) === null, "encoded word refused as an address: $enc");
}
ok(Nieuwsbrief::normalEmail("o'neil+a=b?c@example.org") === "o'neil+a=b?c@example.org", 'unusual but plain address accepted');
$r = $nb->handle('POST', [], ['email' => 'x@example.org', 'lang' => 'en', 'form_token' => $nb->formToken($now - 10)], $json);
ok($r->status === 409 && $mails === [], 'JS request without proof of work: try again');
$r = js_signup($nb, 'de@example.org', 'xx', $json, $now);
ok(json_decode($r->body, true)['message'] === $texts['langs']['en']['check_inbox'], 'unknown language: English');
ok(str_contains($mails[0]['body'], 'https://www.example.org/nieuwsbrief/aanmelden.php?a=bevestig'), 'each language has its own base address');

// The confirmation mail offers no way to unsubscribe: nobody has signed up
// yet, and using it would store an address that was never confirmed.
foreach (Nieuwsbrief::LANGS as $l) {
    $mails = [];
    js_signup($nb, "taal-$l@example.org", $l, ['HTTP_ACCEPT' => 'application/json', 'REMOTE_ADDR' => '198.51.100.99'], $now);
    $sent = ($mails[0]['body'] ?? '') . "\n" . json_encode($mails[0]['headers'] ?? [], JSON_UNESCAPED_SLASHES);
    ok(count($mails) === 1 && str_contains($sent, 'a=bevestig')
       && !preg_match('/a=afmelden|List-Unsubscribe|unsubscri|afmeld|abmeld|désinscri|\{[a-z]+\}/iu', $sent), "$l: confirmation mail without unsubscribe link or header");
}

// ---- Sign-up without JavaScript ----------------------------------------------
$mails = [];
$r = $nb->handle('POST', [], ['email' => 'plain@example.org', 'lang' => 'de', 'website' => ''], $plain);
ok($r->status === 200 && $mails === [] && str_contains($r->body, 'name="form_token"'), 'no JS: one more click first');
ok(str_contains($r->body, $texts['langs']['de']['one_more_title']) && str_contains($r->body, '<html lang="de">'), 'that page is in German');
ok(str_contains($r->body, 'value="plain@example.org"'), 'address kept');
preg_match('/name="form_token" value="([^"]+)"/', $r->body, $tm);
$r = $nb->handle('POST', [], ['email' => 'plain@example.org', 'lang' => 'de', 'website' => '', 'form_token' => $tm[1]], $plain);
ok($mails === [] && str_contains($r->body, 'name="form_token"'), 'clicked within 3 s: asked again');
$now += 4;
$r = $nb->handle('POST', [], ['email' => 'plain@example.org', 'lang' => 'de', 'website' => '', 'form_token' => $tm[1]], $plain);
ok($r->status === 200 && count($mails) === 1 && str_contains($r->body, $texts['langs']['de']['check_inbox_title']), 'no JS: mail sent');
ok(str_contains($r->headers['Content-Type'], 'text/html'), 'HTML answer');

// Rate limit without JS: 3 per hour per IP (other IPs are not affected).
$codes = [];
for ($i = 0; $i < 3; $i++) {
    $r = $nb->handle('POST', [], ['email' => "p$i@example.org", 'lang' => 'de', 'form_token' => $nb->formToken($now - 10)], $plain);
    $codes[] = $r->status;
}
ok($codes === [200, 200, 429], 'no JS: 4th sign-up from one IP in an hour is refused ' . implode(',', $codes));
$r = $nb->handle('POST', [], ['email' => 'q@example.org', 'lang' => 'de', 'form_token' => $nb->formToken($now - 10)],
    ['REMOTE_ADDR' => '198.51.100.7']);
ok($r->status === 200, 'another IP still works');
$now += 3600;
$r = $nb->handle('POST', [], ['email' => 'p9@example.org', 'lang' => 'de', 'form_token' => $nb->formToken($now - 10)], $plain);
ok($r->status === 200, 'an hour later the IP may again');

// The temp folder never holds an IP address or an e-mail address.
$all = '';
foreach (glob("$tmp/*") as $f) {
    $all .= basename($f) . "\n" . file_get_contents($f) . "\n";
}
ok($all !== '' && !str_contains($all, '192.0.2') && !str_contains($all, '@') && !str_contains($all, 'example'), 'temp files hold no IP or address');

// Per address: at most 2 mails a day, then the same answer without a mail.
$mails = [];
for ($i = 0; $i < 3; $i++) {
    $r = js_signup($nb, 'flood@example.org', 'en', ['HTTP_ACCEPT' => 'application/json', 'REMOTE_ADDR' => "203.0.113.$i"], $now);
    ok($r->status === 200, "flood $i answers ok");
}
ok(count($mails) === 2, 'third mail to one address in a day is not sent');

// name+tag@ is the same mailbox.
$mails = [];
for ($i = 0; $i < 3; $i++) {
    js_signup($nb, "tag+$i@example.org", 'en', ['HTTP_ACCEPT' => 'application/json', 'REMOTE_ADDR' => "203.0.113.1$i"], $now);
}
ok(count($mails) === 2, 'plus addresses count as one mailbox');
ok(js_signup($nb, '+@example.org', 'en', $json, $now)->status === 200, 'an address that starts with + is left alone');

// IPv6: one connection has a whole /64, so that is what counts.
$codes = [];
for ($i = 1; $i <= 4; $i++) {
    $codes[] = $nb->handle('POST', [], ['email' => "v6-$i@example.org", 'lang' => 'en', 'form_token' => $nb->formToken($now - 10)],
        ['REMOTE_ADDR' => "2001:db8:1:2::$i"])->status;
}
ok($codes === [200, 200, 200, 429], 'other addresses in one /64 share the limit ' . implode(',', $codes));
ok(Nieuwsbrief::ipBlock('2001:db8:1:3::1') !== Nieuwsbrief::ipBlock('2001:db8:1:2::1'), 'another /64 is another connection');
ok(Nieuwsbrief::ipBlock('::ffff:192.0.2.1') === '192.0.2.1' && Nieuwsbrief::ipBlock('192.0.2.1') === '192.0.2.1', 'IPv4 stays one address');

// All mails together, per day: then an honest answer, the same for every address.
$tmp2 = "$tmp-2";
$few = new Nieuwsbrief(['limit_global_day' => 2, 'tmp_dir' => $tmp2] + $cfg, $texts, $mailer, $http, $clock);
$mails = [];
$codes = [];
foreach (['d1', 'd2', 'd3', 'd1'] as $i => $u) {
    $codes[] = js_signup($few, "$u@example.org", 'en', ['HTTP_ACCEPT' => 'application/json', 'REMOTE_ADDR' => "203.0.113.2$i"], $now)->status;
    $now += 3600;
    if (intdiv($now, 86400) !== intdiv($now - 3600 * ($i + 1), 86400)) {
        ok(false, 'this test must stay within one day');
    }
}
ok($codes === [200, 200, 503, 503] && count($mails) === 2, 'daily total reached: no mail, and the answer says so ' . implode(',', $codes));
foreach (glob("$tmp2/*") as $f) {
    unlink($f);
}
@rmdir($tmp2);

// ---- Confirm ---------------------------------------------------------------
$requests = [];
$r = $nb->handle('GET', $confirm, [], $plain);
ok($r->status === 200 && str_contains($r->body, 'method="post"') && $requests === [], 'GET on the confirm link: only a button');
ok(str_contains($r->body, $texts['langs']['nl']['confirm_ask_button']), 'button in Dutch');
$bad = $confirm;
$bad['s'] = str_repeat('a', 64);
ok($nb->handle('POST', [], $bad, $plain)->status === 400, 'forged confirm link');
$bad = $confirm;
$bad['e'] = Nieuwsbrief::b64url('ander@example.org');
ok($nb->handle('POST', [], $bad, $plain)->status === 400, 'confirm link for another address');
$r = $nb->handle('POST', [], $confirm, $plain);
ok($r->status === 200 && str_contains($r->body, $texts['langs']['nl']['confirmed_title']), 'confirmed');
$file = 'events/' . gmdate('Y-m', $now) . '.txt';
ok(isset($repo[$file]), "stored in $file");
$events = decrypt_lines($repo[$file][0] ?? '', $kp);
ok(count($events) === 1 && $events[0]['email'] === 'iemand@example.org' && $events[0]['event'] === 'subscribe'
   && $events[0]['lang'] === 'nl' && preg_match('/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$/', $events[0]['ts']) === 1, 'record decrypts');
ok(str_contains($events[0]['unsubscribe'] ?? '', 'a=afmelden'), 'record has the unsubscribe link');
ok(!str_contains($repo[$file][0], 'iemand'), 'file holds no plain address');
$put = json_decode((string)end($requests)[3], true);
ok($put['message'] === 'Newsletter: event' && end($requests)[2]['Authorization'] === 'Bearer test-token', 'PUT message and token');
$r = $nb->handle('POST', [], $confirm, $plain);
ok(count(decrypt_lines($repo[$file][0], $kp)) === 1 && $r->status === 200, 'confirming twice stores once');
$now2 = $now;
$now = (int)$confirm['t'] + 8 * 86400;
$c2 = $confirm;
$c2['s'] = hash_hmac('sha256', "confirm\0iemand@example.org|nl|" . $c2['t'], $cfg['secret']);
ok($nb->handle('POST', [], $c2, $plain)->status === 410, 'confirm link older than 7 days');
$now = $now2;

// ---- Unsubscribe, with a sha conflict on the way ------------------------------
$forced = [409];
$r = $nb->handle('POST', [], $unsub, $plain);
ok($r->status === 200 && str_contains($r->body, $texts['langs']['nl']['unsubscribed_title']), 'unsubscribed after a 409');
$lines = array_values(array_filter(explode("\n", $repo[$file][0])));
ok(count($lines) === 3 && $lines[1] === 'OTHER', 'retry kept the other writer\'s line');
$events = decrypt_lines($repo[$file][0], $kp);
ok(count($events) === 2 && $events[1]['event'] === 'unsubscribe', 'unsubscribe event stored');
// RFC 8058 one-click: POST to the link from the mail header.
$r = $nb->handle('POST', $unsub, ['List-Unsubscribe' => 'One-Click'], []);
ok($r->status === 200 && count(decrypt_lines($repo[$file][0], $kp)) === 3, 'one-click unsubscribe');
$r = $nb->handle('GET', $unsub, [], $plain);
ok(str_contains($r->body, $texts['langs']['nl']['unsubscribe_ask_button']) && count(decrypt_lines($repo[$file][0], $kp)) === 3, 'GET on the unsubscribe link: only a button');

// Old links (base64url of the plain address, mails from before the change)
// still work.
$old = $unsub;
$old['e'] = Nieuwsbrief::b64url('iemand@example.org');
$n = count(decrypt_lines($repo[$file][0], $kp));
$r = $nb->handle('POST', [], $old, $plain);
ok($r->status === 200 && count(decrypt_lines($repo[$file][0], $kp)) === $n + 1, 'old-style unsubscribe link still works');

// ---- GitHub trouble ------------------------------------------------------------
$forced = [500];
$r = $nb->handle('POST', [], $unsub, $plain);
ok($r->status === 503 && str_contains($r->body, $texts['langs']['nl']['store_failed_title']), 'GitHub error: clear message, 503');
$forced = [409, 409, 409, 409, 409];
ok($nb->handle('POST', [], $unsub, $plain)->status === 503, 'endless conflicts give up');
$forced = [];

// ---- Pages ---------------------------------------------------------------------
$r = $nb->handle('GET', ['a' => 'iets'], [], $plain);
ok($r->status === 404 && str_contains($r->body, 'noindex'), 'unknown action: 404, not indexed');
ok(!preg_match('/<script|style=/', $r->body), 'pages have no inline script or style');
ok($nb->handle('GET', ['a' => 'afmelden', 'e' => '!!', 's' => 'x'], [], $plain)->status === 400, 'broken link');

// ---- Many events ---------------------------------------------------------------
// One link cannot add lines without end; a new day it works again.
$now += 86400;
$file = 'events/' . gmdate('Y-m', $now) . '.txt';
$repo = [];
$codes = [];
for ($i = 0; $i < 7; $i++) {
    $codes[] = $nb->handle('POST', $unsub, ['List-Unsubscribe' => 'One-Click'], [])->status;
}
ok($codes === [200, 200, 200, 200, 200, 429, 429], 'unsubscribe: at most 5 lines per address per day ' . implode(',', $codes));
ok(count(decrypt_lines($repo[$file][0], $kp)) === 5, '5 lines stored');
$now += 86400;
$forced = [500, 500, 500, 500, 500, 500];
for ($i = 0; $i < 6; $i++) {
    $nb->handle('POST', [], $unsub, $plain);
}
ok($nb->handle('POST', [], $unsub, $plain)->status === 200, 'failed attempts do not count');
// A full events file: the next event goes into a second file, and a third.
$file = 'events/' . gmdate('Y-m', $now) . '.txt';
$second = 'events/' . gmdate('Y-m', $now) . '_2.txt';
$third = 'events/' . gmdate('Y-m', $now) . '_3.txt';
$full = str_repeat(str_repeat('A', 99) . "\n", 7001);
$repo = [$file => [$full, 'f1']];
ok($nb->store('vol@example.org', 'nl', 'unsubscribe') && $repo[$file][0] === $full, 'full file is left alone');
ok(count(decrypt_lines($repo[$second][0] ?? '', $kp)) === 1, 'the event is in the second file');
$repo[$second] = [$full, 'f2'];
ok($nb->store('vol@example.org', 'nl', 'subscribe') && count(decrypt_lines($repo[$third][0] ?? '', $kp)) === 1, 'then the third');

// Clean up.
foreach (glob("$tmp/*") as $f) {
    unlink($f);
}
@rmdir($tmp);
echo "$checks checks, $failures failures\n";
exit($failures === 0 ? 0 : 1);
