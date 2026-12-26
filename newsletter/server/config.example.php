<?php
// Example config. Copy it to a place OUTSIDE the web root, as
// newsletter-private/config.php next to (not in) the web folder, and fill
// in the values. Never put the filled-in file in git or in the web folder.
// Steps: README.md, "Set-up".
return [
    // A long random secret for the signed links, tokens and rate-limit
    // hashes (at least 32 characters). Make one with:
    //   python3 -c "import secrets; print(secrets.token_urlsafe(48))"
    // Changing it later makes the links in mails already sent stop working.
    'secret' => 'FILL-IN-a-long-random-secret',

    // Sender of the confirmation mail: an address on your own domain that
    // the host may send from, for example 'Example <news@…>'.
    'from' => 'FILL-IN Example <address@your-domain>',

    // Fine-grained GitHub token: only the private newsletter repo,
    // permission "Contents: Read and write", nothing else.
    'github_token' => 'FILL-IN-github_pat_…',
    'github_repo' => 'FILL-IN-owner/private-repo',
    // One file per month keeps each file small for the GitHub API.
    'github_path' => 'events/{year}-{month}.txt',
    'github_branch' => '',   // empty = the repo's default branch

    // Public key from tools/nieuwsbrief_sleutel.py (base64). The private
    // key stays on your own computer.
    'public_key' => 'FILL-IN-public-key',

    // Folder for short-lived rate-limit files (keyed hashes, never an IP
    // address). Empty = the system temp folder. Best outside the web root.
    // 'tmp_dir' => __DIR__ . '/tmp',

    // Limits (optional): sign-ups per IP per hour with and without
    // JavaScript, mails per address per day, mails per hour and per day in
    // total. Keep the last one below the daily mail limit of your host.
    // 'limit_ip' => 10, 'limit_ip_nojs' => 3, 'limit_address' => 2,
    // 'limit_global' => 60, 'limit_global_day' => 100,
    // Proof-of-work difficulty: the highest number to try (about half on
    // average; 50000 takes well under a second on a phone).
    // 'pow_max' => 50000,
];
