<!--
################################################################################
#     Part of shinsenter/php: https://code.shin.company/php
#     Copyright (c) Mai Nhut Tan <shin@shin.company>
#     SPDX-License-Identifier: GPL-3.0-or-later
#     If you reuse it, keep this notice and credit the project.
################################################################################
-->

# Accessibility

This project ships Docker images and documentation. It has no user interface, so accessibility here means documentation that everyone can read and use, including with a screen reader, a text browser or a translation tool. We have not run a formal audit.

## What we aim for

- Headings follow a clear order (one `#`, then `##`, then `###`), so readers can jump between sections.
- Link text says where the link goes. We avoid "click here".
- Code blocks name their language (`shell`, `yaml`, `Dockerfile`), and commands can be copied as they are.
- Images have alt text. Information in an image is also written in the text.
- Meaning does not depend on color or emoji alone. Emoji decorate a line, and the text still says the same thing without them.
- Short sentences in plain English, with terms explained the first time they appear.
- Tables stay small and have a header row.

## Tell us about a problem

If something in the docs is hard to read or use, open an [issue](https://code.shin.company/php/issues/new) or send a pull request. Say which page you used and what got in the way. See [CONTRIBUTING.md](../CONTRIBUTING.md).
