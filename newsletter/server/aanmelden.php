<?php
// Newsletter sign-up: the one public endpoint (/nieuwsbrief/aanmelden.php).
// The logic is in lib.php; the words in teksten.json (see
// teksten.example.json). The config with the secrets lives OUTSIDE the web
// root (README.md, "Set-up"):
//   1. the path in the environment variable NEWSLETTER_CONFIG, or else
//   2. <folder above the web root>/newsletter-private/config.php
declare(strict_types=1);

require __DIR__ . '/lib.php';

function nb_config_path(): string
{
    $env = getenv('NEWSLETTER_CONFIG');
    if (is_string($env) && $env !== '') {
        return $env;
    }
    $root = (string)($_SERVER['DOCUMENT_ROOT'] ?? dirname(__DIR__));
    return dirname(rtrim($root, '/')) . '/newsletter-private/config.php';
}

function nb_send(NbResponse $r): void
{
    http_response_code($r->status);
    foreach ($r->headers as $k => $v) {
        header("$k: $v");
    }
    echo $r->body;
}

$texts = json_decode((string)@file_get_contents(__DIR__ . '/teksten.json'), true);
$cfgPath = nb_config_path();
$cfg = is_file($cfgPath) ? require $cfgPath : null;
try {
    if (!is_array($texts) || !is_array($cfg)) {
        throw new RuntimeException('config or teksten.json not found');
    }
    $nb = new Nieuwsbrief($cfg, $texts);
    $method = strtoupper((string)($_SERVER['REQUEST_METHOD'] ?? 'GET'));
    nb_send($nb->handle($method, $_GET, $_POST, $_SERVER));
} catch (Throwable $e) {
    error_log('newsletter: ' . $e->getMessage());
    http_response_code(503);
    header('Content-Type: text/plain; charset=utf-8');
    header('Cache-Control: no-store');
    echo "Service unavailable.\n";
}
