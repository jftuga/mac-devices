# Replaces personal data in a page saved by "mac-devices --html" with fictitious values.
# Only text that a reader sees is changed, so styles, scripts and markup stay intact.
# The same original always gets the same replacement, and every run produces the same replacements.
"""Sanitizes the HTML output of mac-devices."""

import html
import random
import re
import uuid
from collections.abc import Callable

# Shown in italics, so that it reads as a placeholder.
FAKE_OWNER = "my-username"
FAKE_HOSTNAME = "my-mac"
# Reserved for documentation by RFC 7042, so it never belongs to a real device.
FAKE_MAC_PREFIX = ("00", "00", "5e", "00", "53")
# A shorter serial number or Thunderbolt ID does not identify a device, and replacing it could change unrelated text.
MIN_SERIAL_LENGTH = 4

# Everything the reader sees, which leaves out the styles before it and the scripts after it.
VISIBLE_PATTERN = re.compile(r"<header>.*</footer>", re.DOTALL)
# The text between two tags.
TEXT_PATTERN = re.compile(r"(?<=>)[^<>]+(?=<)")
# The hostname is the only bold item in the description of the Mac.
HOSTNAME_PATTERN = re.compile(r'<ul class="identity"[^>]*><li><b>([^<]+)</b>')
SERIAL_PATTERN = re.compile(r"<dt>Serial</dt><dd>([^<]+)</dd>")
# Thunderbolt IDs are bare hexadecimal numbers. USB IDs start with 0x and only describe a port, so they do not match.
THUNDERBOLT_ID_PATTERN = re.compile(r"<code>([0-9a-f]+)</code>")
# 8-4-4-4-12 hexadecimal digits, without a letter or digit on either side.
UUID_PATTERN = re.compile(r"(?<![0-9a-z])[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}(?![0-9a-z])", re.IGNORECASE)
# Six pairs of hexadecimal digits, all separated by the same colon or hyphen, without a letter or digit on either side.
MAC_PATTERN = re.compile(r"(?<![0-9a-z])[0-9a-f]{2}([:-])(?:[0-9a-f]{2}\1){4}[0-9a-f]{2}(?![0-9a-z])", re.IGNORECASE)
# Everything before the first possessive, such as "John Smith" in "John Smith’s iPhone" or "James" in "James’ iPhone".
# The apostrophe can be curly or straight.
OWNER_PATTERN = re.compile(r"^.+?(?=[’']s\b|(?<=s)[’'] )")


class PageSanitizer:
    """Replaces personal data in one page with fictitious values."""

    def __init__(self, username: str) -> None:
        """Creates a sanitizer.

        Args:
            username: The login name to replace wherever it appears as a word.

        Raises:
            ValueError: If the username is blank.
        """
        if not username.strip():
            raise ValueError("username must not be blank")
        # The username without a letter or digit on either side. A plural s may follow, as in the hostname "johns-mac".
        self._username_pattern = re.compile(rf"(?<![^\W_]){re.escape(username)}(?=s?(?![^\W_]))", re.IGNORECASE)
        self._random = random.Random(0)
        self._replacements: dict[str, str] = {}
        self._mac_count = 0

    def sanitize(self, page: str) -> str:
        """Replaces the personal data in a page.

        Args:
            page: The HTML saved by mac-devices.

        Returns:
            The same page with fictitious values.

        Raises:
            ValueError: If the page does not have the expected structure, because personal data could then be missed.
        """
        visible = VISIBLE_PATTERN.search(page)
        hostname = HOSTNAME_PATTERN.search(page)
        if visible is None or hostname is None:
            raise ValueError("the page does not look like mac-devices --html output")
        # A whole word, so that a Mac named "mac" does not change "macOS".
        hostname_pattern = re.compile(rf"\b{re.escape(html.unescape(hostname.group(1)))}\b")
        serials = self._serial_replacements(visible.group())
        sanitized = TEXT_PATTERN.sub(lambda text: self._sanitize_text(text.group(), hostname_pattern, serials), visible.group())
        return page[: visible.start()] + sanitized + page[visible.end() :]

    def _serial_replacements(self, visible: str) -> dict[str, str]:
        """Finds serial numbers and Thunderbolt IDs, which can only be recognized by their position in the page.

        Args:
            visible: The visible part of the page.

        Returns:
            Fictitious values by original, longest original first so that no value is replaced inside a longer one.
        """
        serials = {html.unescape(value) for value in SERIAL_PATTERN.findall(visible) + THUNDERBOLT_ID_PATTERN.findall(visible)}
        longest_first = sorted(serials, key=lambda serial: (-len(serial), serial))
        return {serial: self._fake_for(serial, self._fake_serial) for serial in longest_first if len(serial) >= MIN_SERIAL_LENGTH}

    def _sanitize_text(self, escaped: str, hostname_pattern: re.Pattern[str], serials: dict[str, str]) -> str:
        """Replaces the personal data in one piece of text.

        Args:
            escaped: The text as written in the HTML.
            hostname_pattern: Matches the hostname of the Mac.
            serials: Fictitious serial numbers and Thunderbolt IDs by original.

        Returns:
            The sanitized text as HTML, with the fictitious owner in italics.
        """
        text = hostname_pattern.sub(FAKE_HOSTNAME, html.unescape(escaped))
        # Anywhere in the text, because a driver can build a longer ID around a serial number.
        for original, fake in serials.items():
            text = text.replace(original, fake)
        text = UUID_PATTERN.sub(lambda match: self._fake_for(match.group(), self._fake_uuid), text)
        text = MAC_PATTERN.sub(self._replace_mac, text)
        text = OWNER_PATTERN.sub(FAKE_OWNER, text)
        text = self._username_pattern.sub(FAKE_OWNER, text)
        return html.escape(text, quote=False).replace(FAKE_OWNER, f"<em>{FAKE_OWNER}</em>")

    def _replace_mac(self, match: re.Match[str]) -> str:
        """Replaces a MAC address and keeps its separator.

        Args:
            match: A match of MAC_PATTERN.

        Returns:
            The fictitious address.
        """
        separator = match.group(1)
        # Both spellings of one address share a replacement.
        fake = self._fake_for(match.group().lower().replace("-", ":"), self._fake_mac)
        return fake.replace(":", separator)

    def _fake_for(self, original: str, generate: Callable[[str], str]) -> str:
        """Returns the fictitious value for an original, generating it the first time.

        Args:
            original: The value to replace.
            generate: Makes a fictitious value from the original.

        Returns:
            The fictitious value.
        """
        if original not in self._replacements:
            self._replacements[original] = generate(original)
        return self._replacements[original]

    def _fake_uuid(self, _original: str) -> str:
        """Makes a random UUID.

        Args:
            _original: Unused, because every UUID has the same shape.

        Returns:
            The UUID in capitals, as macOS writes them.
        """
        return str(uuid.UUID(int=self._random.getrandbits(128), version=4)).upper()

    def _fake_mac(self, _original: str) -> str:
        """Makes the next MAC address in the documentation range.

        Args:
            _original: Unused, because every address has the same shape.

        Returns:
            The address, separated by colons.

        Raises:
            RuntimeError: If all 255 addresses are used.
        """
        self._mac_count += 1
        if self._mac_count > 0xFF:
            raise RuntimeError("too many MAC addresses to replace")
        return ":".join((*FAKE_MAC_PREFIX, f"{self._mac_count:02x}"))

    def _fake_serial(self, original: str) -> str:
        """Makes a random serial number of the same length.

        Args:
            original: The serial number or Thunderbolt ID to replace.

        Returns:
            Random hexadecimal digits.
        """
        return "".join(self._random.choices("0123456789abcdef", k=len(original)))
