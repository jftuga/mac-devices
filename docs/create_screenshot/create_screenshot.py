# /// script
# requires-python = ">=3.14"
# dependencies = ["playwright==1.66.1"]
# ///
# Creates the README screenshot of the "mac-devices --html" page, in light mode.
# It runs mac-devices, replaces personal data with fictitious values, and photographs the header and some of the device types with Chromium.
# The image is saved beside this script, and "make screenshot" moves it to docs/.
# Run from the project root: uv run docs/create_screenshot/create_screenshot.py
# Each Playwright version needs its own Chromium, so update the install command in README.md together with the version above.
"""Creates a sanitized screenshot of the mac-devices web page."""

import argparse
import getpass
import subprocess
import tempfile
from pathlib import Path

from page_sanitizer import PageSanitizer
from playwright.sync_api import Browser, Page, sync_playwright

OUTPUT_PATH = Path(__file__).parent / "screenshot-light.png"
# Wide enough that UUIDs fit on one line. A wider page would make the text too small once GitHub shrinks the image.
PAGE_WIDTH = 1280
# Twice the pixels keeps the text sharp on Retina displays.
PIXEL_RATIO = 2
# The device types to list, in the order of the page. The others are unchecked to keep the image short, but the header still counts them.
SECTIONS = ("displays", "thunderbolt", "network")


def parse_arguments() -> argparse.Namespace:
    """Reads the command line.

    Returns:
        The parsed arguments.
    """
    parser = argparse.ArgumentParser(description="Create a sanitized README screenshot of the mac-devices web page.")
    parser.add_argument("--binary", type=Path, default=Path(".build/release/mac-devices"), help="mac-devices program to run (default: %(default)s)")
    return parser.parse_args()


def generate_page(binary: Path) -> str:
    """Runs mac-devices and returns the page it saves.

    Args:
        binary: The mac-devices program.

    Returns:
        The HTML of the page.

    Raises:
        FileNotFoundError: If the program does not exist.
        subprocess.CalledProcessError: If a device type could not be read, because the screenshot would show the error.
    """
    if not binary.is_file():
        raise FileNotFoundError(f"{binary} does not exist. Run make first.")
    # The original page holds personal data, so it is deleted together with the directory.
    with tempfile.TemporaryDirectory() as directory:
        result = subprocess.run([binary.resolve(), "--html"], cwd=directory, check=True, stdout=subprocess.PIPE, text=True)
        return (Path(directory) / result.stdout.strip()).read_text(encoding="utf-8")


def select_sections(page: Page) -> None:
    """Checks only the chosen device types, with the page's own controls so that the checkboxes match the list.

    Args:
        page: The open page.

    Raises:
        RuntimeError: If a chosen device type has no checkbox.
    """
    page.locator("#categories button[value=none]").click()
    for section in SECTIONS:
        label = page.locator(f"#categories label:has([value={section}])")
        if label.count() != 1:
            raise RuntimeError(f"the page has no checkbox for {section}")
        # The checkbox itself is invisible, so its label is clicked instead.
        label.click()


def take_screenshot(browser: Browser, page_html: str) -> None:
    """Saves an image of the header and the chosen sections.

    Args:
        browser: The browser to use.
        page_html: The sanitized page.

    Raises:
        RuntimeError: If a chosen section is not on the page.
    """
    page = browser.new_page(viewport={"width": PAGE_WIDTH, "height": 1000}, device_scale_factor=PIXEL_RATIO, color_scheme="light")
    page.set_content(page_html)
    select_sections(page)
    # Moves the pointer away, so that no control is drawn as if it were pointed at.
    page.mouse.move(0, 0)
    boxes = [section.bounding_box() for section in page.locator("main section:not([hidden])").all()]
    bottoms = [box["y"] + box["height"] for box in boxes if box is not None]
    if len(bottoms) != len(SECTIONS):
        raise RuntimeError(f"expected the sections {', '.join(SECTIONS)}, but found {len(bottoms)} of them")
    clip = {"x": 0, "y": 0, "width": PAGE_WIDTH, "height": int(max(bottoms))}
    # Disabling animations finishes them, so the cables are fully drawn.
    page.screenshot(path=OUTPUT_PATH, clip=clip, full_page=True, animations="disabled")
    page.close()


def main() -> None:
    """Creates the screenshot and prints its path."""
    arguments = parse_arguments()
    page_html = PageSanitizer(getpass.getuser()).sanitize(generate_page(arguments.binary))
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch()
        take_screenshot(browser, page_html)
        browser.close()
    print(OUTPUT_PATH)


if __name__ == "__main__":
    main()
