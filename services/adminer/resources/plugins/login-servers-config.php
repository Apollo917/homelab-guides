<?php
require_once('plugins/login-servers.php');

return new AdminerLoginServers([
    // Label shown in the dropdown => connection details
    // Add one line per server, the driver for MySQL/MariaDB is called 'server'
    'PostgreSQL' => ['server' => '<POSTGRES_STACK_NAME>_db', 'driver' => 'pgsql'],
]);
