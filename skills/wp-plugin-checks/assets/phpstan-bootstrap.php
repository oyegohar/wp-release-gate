<?php
/**
 * Constants WordPress and your plugin define at runtime, so PHPStan knows they exist.
 * The values don't matter, only the names and types. Add your plugin's own constants
 * (the ones it defines in its main file) below the WordPress ones.
 */

define( 'WPINC', 'wp-includes' );
define( 'AUTH_COOKIE', 'wordpress_x' );
define( 'SECURE_AUTH_COOKIE', 'wordpress_sec_x' );
define( 'LOGGED_IN_COOKIE', 'wordpress_logged_in_x' );
define( 'COOKIEPATH', '/' );
define( 'SITECOOKIEPATH', '/' );
define( 'ADMIN_COOKIE_PATH', '/wp-admin' );
define( 'PLUGINS_COOKIE_PATH', '/wp-content/plugins' );
define( 'COOKIE_DOMAIN', '' );
define( 'COOKIEHASH', 'x' );

// Your plugin's constants, for example:
// define( 'MYPLUGIN_VERSION', '1.0.0' );
// define( 'MYPLUGIN_DIR', '/x/my-plugin/' );
// define( 'MYPLUGIN_URL', 'https://example.test/wp-content/plugins/my-plugin/' );
