<?php
/**
 * Copy this file to config.php (same folder) and fill the real values.
 * config.php is never committed and is blocked from the web by .htaccess.
 * On AwardSpace the database host, name and user are in the control panel
 * under "MySQL Databases"; the password is in the vault item
 * "AwardSpace MySQL naqaae".
 */
return [
    'db' => [
        'host'     => 'localhost',
        'port'     => 3306,
        'name'     => 'DB_NAME',
        'user'     => 'DB_USER',
        'password' => 'DB_PASSWORD',
        'charset'  => 'utf8mb4',
    ],
    'app' => [
        // Only this origin may call the API from a browser.
        'origin'          => 'http://nreldn.atwebpages.com',
        'access_ttl'      => 900,        // 15 minutes
        'refresh_ttl'     => 1209600,    // 14 days
        'setup_key'       => 'CHANGE_ME_TO_A_LONG_RANDOM_STRING',
        'debug'           => false,
    ],
];
