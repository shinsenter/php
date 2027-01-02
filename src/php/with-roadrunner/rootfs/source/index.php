<?php
require __DIR__ . '/vendor/autoload.php';

use Spiral\Goridge\Frame;
use Spiral\Goridge\Relay;
use Spiral\RoadRunner\Environment;
use Spiral\RoadRunner\Worker;

// No spiral/roadrunner-http: each release for PHP 8.0 has a security advisory.
// The header is the protobuf message Response{status: 200}.
$relay  = Relay::create(Environment::fromGlobals()->getRelayAddress());
$worker = new Worker($relay);
$header = "\x08\xC8\x01";

while ($worker->waitPayload()) {
    ob_start();
    if ((bool) trim((string) shell_exec('is-debug && echo 1 || echo 0'))) {
        phpinfo();
    } else {
        echo 'It works!';
    }

    $body = (string) ob_get_clean();
    $relay->send(new Frame($header . $body, [strlen($header)], Frame::CODEC_PROTO));
}
