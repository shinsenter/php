<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Extending the Images

Part of the [PHP Docker Images](https://code.shin.company/php) README.

## Pre-installed PHP Extensions

Common PHP extensions are pre-installed so projects can start quickly.

```list
apcu
bcmath
calendar
exif
gd
gettext
igbinary
intl
msgpack
mysqli
opcache
pcntl
pdo_mysql
pdo_pgsql
pgsql
redis
sodium
tidy
uuid
yaml
zip
```

> [!NOTE]
> Extensions that are already included in the official PHP images are not listed here.

> [!TIP]
> Run `docker run --rm shinsenter/php:8.6-cli php -m` (replace `8.6` as needed) to see installed extensions.


## Hooks

Hooks let you customize runtime behavior. Put an executable file named after the hook in `$APP_PATH/hooks/` or `/etc/hooks/` (or in a subfolder of that name).

Supported hooks:

| Hook name | When it runs | Example use |
|---|---|---|
| `onboot` | At container start or restart | Send startup notification |
| `first-run` | Only the first time the container starts | Initialize database |
| `rebooted` | Every container restart | Check crash logs |
| `config-test` | Before `migration`, when the container starts its servers. A failure stops it | Check settings |
| `migration` | Run database migrations | Apply DB migrations |
| `onready` | After `migration`, when the app is almost ready | Warm up caches |
| `onlive` | After the web server starts and `healthcheck` passes | Trigger a webhook |
| `onexit` | When the services stop, in the server images. Not with a command of your own | Flush or notify |
| `post-create-project` | After a new project is created | Run the app installer |

Example: To install PHP modules on first run, add `hooks/first-run` or `hooks/first-run/install-modules`.

Enable `DEBUG=1` to see which hooks run.

A script that fails is logged with its name and exit code, and the next one runs. A failing `migration` or `onready` script does not stop the container. A failing `config-test` script does.

A failing `first-run`, `onboot` or `rebooted` script in `$APP_PATH/hooks/` stops the container with the exit code of the script, and so does a failing `bootstrap` script there in the server images. The same script in `/etc/hooks/` is only logged, and the container starts.

### When `onlive` runs

By default, `onlive` waits up to 60 seconds for `healthcheck` to pass, and is skipped if it never does.

An app that answers with a redirect or an error at start can set `ONLIVE_WAIT_CODES`, an extended regular expression for the HTTP status codes to accept. `onlive` then runs as soon as `HEALTH_CHECK_URL` answers with a matching code. The URL is requested as is, so a URL ending in `/healthz` only proves that the web server is up.

| Value | Accepts |
|---|---|
| `^[2-5][0-9]{2}$` | Any answer: 2xx, 3xx, 4xx and 5xx |
| `^[2-4][0-9]{2}$` | Anything but a server error |
| `^(200\|302\|401)$` | Only the codes listed |

```yaml
services:
  web:
    image: shinsenter/laravel:latest
    environment:
      # Write $$ for a literal $ in a Compose file
      ONLIVE_WAIT_CODES: "^[2-5][0-9]{2}$$"
    volumes:
      - ./hooks/onlive:/etc/hooks/onlive
```

It does not change what `healthcheck` reports. In RoadRunner images, `DEBUG=1` already sets it to accept any answer.


## Autorun Scripts

Place shell scripts in `/startup/` to run automatically when the container starts. Scripts run in alphabetical order by filename.

Example Dockerfile to add an autorun script:

> [!IMPORTANT]
> Ensure the script is executable.

```Dockerfile
FROM shinsenter/php:8.6-cli

ADD ./autorun/00-migration /startup/00-migration
RUN chmod +x /startup/00-migration

# Add your instructions here
# For example:
# ADD --chown=$APP_USER:$APP_GROUP ./myproject/ /var/www/html/
```

> [!NOTE]
> The startup directory includes `99-greeting`, which prints a welcome message at startup.


### Disable Autorun Scripts

To disable autorun scripts, set `DISABLE_AUTORUN_SCRIPTS=1`:

```shell
docker run -e DISABLE_AUTORUN_SCRIPTS=1 shinsenter/php:8.6-cli bash
```


## Using Cron Jobs

This project supports simple cron jobs; build a custom image for advanced cron features.

Enable cron with `ENABLE_CRONTAB=1`. The service loads jobs from `$CRONTAB_DIR` (default: `/etc/crontab.d`) and runs them as `$APP_USER:$APP_GROUP` (default `www-data:www-data`), with `$CRONTAB_HOME` (default: `/var/www/html`) as the home and working directory. Job output goes to `docker logs`, and is also mailed through your `SMTP_*` settings when `CRONTAB_MAILTO` is set.

Example Dockerfile to add a crontab:

```Dockerfile
FROM shinsenter/php:latest

ENV ENABLE_CRONTAB=1

# create crontab entry via RUN instruction
RUN echo '* * * * * echo "This line will run every minute!" | tee /tmp/cron-every-minute.txt' >> /etc/crontab.d/sample1;

# or copy crontab entries via ADD instruction
ADD ./sample2 /etc/crontab.d/
```

Crontab entry format:

```
# .---------------- minute (0 - 59)
# |  .------------- hour (0 - 23)
# |  |  .---------- day of month (1 - 31)
# |  |  |  .------- month (1 - 12) OR jan,feb,...
# |  |  |  |  .---- day of week (0 - 6) OR sun,mon,...
# |  |  |  |  |
# *  *  *  *  *  command to be executed
```

You can set cron jobs directly via the `CRONTAB_SETTINGS` environment variable in docker-compose:

```yml
services:
  web:
    image: shinsenter/php:8.6-fpm-nginx
    environment:
      ENABLE_CRONTAB: "1"
      CRONTAB_SETTINGS: "* * * * * echo 'This line will run every minute!' | tee /tmp/cron-every-minute.txt"
```

For more cron-related variables, see [System settings](settings.md).

`sendmail` does not speak SMTP on its standard input (`-bs`). For Laravel's `sendmail` mailer, set `MAIL_SENDMAIL_PATH="/usr/sbin/sendmail -t -i"`.

## Debian and Alpine differences

The two use different C libraries, so a few things do not behave alike.

| Feature | Debian | Alpine |
|---|---|---|
| `intl` locales | All | English only, so `de_DE` numbers come out as `1,234.5` |
| `iconv('UTF-8', 'ASCII//TRANSLIT', 'é')` | `e` | `'e` |
| `setlocale(LC_ALL, 'ja_JP.UTF-8')` | `false` | Accepted, with little effect |
| `ping` as a user other than root | Refused | Works |
| Home of `www-data` | `/var/www` | `/home/www-data` |

For the same results on both, format and transliterate with `intl` (`NumberFormatter`, `transliterator_transliterate`). On Alpine, add the full locale data, about 30 MB:

```Dockerfile
FROM shinsenter/php:8.6-fpm-alpine
RUN pkg-add icu-data-full
```
