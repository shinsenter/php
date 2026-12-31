<!--
################################################################################
#     These setups are part of the project: https://code.shin.company/php
#     Please respect the intellectual effort that went into creating them.
#     If you use or copy these ideas, proper credit would be appreciated.
#      - Author:  Mai Nhut Tan <shin@shin.company>
#      - License: https://code.shin.company/php/blob/main/LICENSE
################################################################################
-->

# Upgrade your PHP with one command

`shinsenter/rector` runs [Rector](https://getrector.com/documentation) on a project you mount. You pick the PHP version to upgrade to, look at the changes, and decide. Every setting is in the [image README](../src/utilities/rector/README.md).

## Ask me first

Commit your work, then run this in the project folder:

```shell
docker run --rm -it -v "$PWD":/app shinsenter/rector:latest
```

It reads your current version from `composer.json`, offers the newest version the image has, and asks whether to preview first. Press Enter to accept the value in brackets.

![Terminal showing the questions: current PHP version, target version, then preview or apply](images/rector-questions.png)

## Look before you apply

```shell
docker run --rm -v "$PWD":/app \
    -e RECTOR_TARGET_PHP=8.6 -e RECTOR_MODE=preview \
    shinsenter/rector:latest
```

Nothing in your code changes. The diff is in `.rector-report/rector.diff`. The exit code is 2 when something would change, so CI can use it.

![Terminal listing the two files and the Rector rules that would apply, with a note that the code was not changed](images/rector-preview.png)

## Apply and review

Run the first command again and choose to apply. In a git project the changes go to a new branch, `migration-to-php-8.6`. Review them with `git diff` and run your tests.

![Terminal showing the changes applied on the branch migration-to-php-8.6 and the git diff summary of three files](images/rector-applied.png)

## What it does not do

It does not update `composer.lock` or your packages, run your tests, or commit anything. Changes that Rector has no rule for are still yours to make.
