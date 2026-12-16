import io
import json
import unittest
from unittest.mock import patch
from flightradar.api import API
from flightradar.coordinates import Area, Point


class TestApi(unittest.TestCase):
    @patch('flightradar.api.urlopen')
    def test_area_uses_north_south_west_east_order(self, request):
        request.return_value = io.BytesIO(b'{}')
        API().get_area(Area(Point(34, -4), Point(36, -2)))
        self.assertIn('bounds=36,34,-4,-2', request.call_args.args[0].full_url)

    @patch('flightradar.api.urlopen')
    def test_search_encodes_spaces_and_uses_timeout(self, request):
        request.return_value = io.BytesIO(json.dumps({'results': []}).encode())
        self.assertEqual(API(timeout=4).get_search_results('Nador airport', 10), [])
        self.assertIn('Nador%20airport', request.call_args.args[0].full_url)
        self.assertEqual(request.call_args.kwargs['timeout'], 4)

    @patch('flightradar.api.urlopen', side_effect=TimeoutError('timeout'))
    def test_network_error_is_not_hidden(self, request):
        with self.assertRaises(TimeoutError):
            API().get_search_results('Nador', 10)

    def test_unrecognized_search_types_are_ignored(self):
        api = API()
        with patch.object(api, 'get_search_results', return_value=[{'type': 'new_type'}]):
            self.assertEqual(list(api.search('Nador')), [])
