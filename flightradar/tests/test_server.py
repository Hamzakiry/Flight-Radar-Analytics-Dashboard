import io
import unittest
from unittest.mock import patch
import serve


class TestLiveProxy(unittest.TestCase):
    def setUp(self):
        serve.cache.update(data=None, at=0, retry_at=0)

    @patch('serve.urllib.request.urlopen')
    def test_refresh_requests_share_one_recent_snapshot(self, request):
        request.return_value = io.BytesIO(b'{"time": 1797448800, "states": []}')
        first = serve.current_states()
        self.assertEqual(serve.current_states(), first)
        self.assertEqual(request.call_count, 1)
        self.assertEqual(request.call_args.kwargs['timeout'], 15)

    @patch('serve.urllib.request.urlopen', side_effect=TimeoutError('source timeout'))
    def test_source_error_never_supplies_demo(self, request):
        with self.assertRaises(TimeoutError):
            serve.current_states()
        self.assertIsNone(serve.cache['data'])

    @patch('serve.urllib.request.urlopen')
    def test_malformed_response_is_not_cached(self, request):
        request.return_value = io.BytesIO(b'{"error": "not a snapshot"}')
        with self.assertRaises(ValueError):
            serve.current_states()
        self.assertIsNone(serve.cache['data'])
