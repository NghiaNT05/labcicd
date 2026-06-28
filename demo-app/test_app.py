import unittest

from app import render_index


class RenderIndexTest(unittest.TestCase):
    def test_shows_version(self):
        self.assertIn("1.2.3", render_index("1.2.3", "host-a"))

    def test_shows_hostname(self):
        self.assertIn("host-a", render_index("dev", "host-a"))

    def test_is_html_document(self):
        html = render_index("dev", "host-a")
        self.assertTrue(html.startswith("<!doctype html>"))
        self.assertIn("</html>", html)


if __name__ == "__main__":
    unittest.main()
