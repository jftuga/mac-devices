# create_screenshot

Creates `docs/screenshot-light.png`, the image in the main README, from the real output of `mac-devices --html`. The hostname, user name, serial numbers, UUIDs, Thunderbolt IDs and MAC addresses are replaced with fictitious values.

Run it from the project root:

```
make screenshot
```

It needs [uv](https://docs.astral.sh/uv/), [oxipng](https://github.com/oxipng/oxipng) and Playwright's Chromium, which is installed with:

```
uv run --with playwright==1.66.1 playwright install chromium-headless-shell
```

Check the image before committing it. Custom names, such as Bluetooth headphones called "Smith Family AirPods", are not replaced.

To list other device types, change `SECTIONS` in `create_screenshot.py`.
