import os
import json

from PyQt5.QtCore import QUrl
from PyQt5.QtWebEngineWidgets import QWebEngineView, QWebEnginePage
from PyQt5.QtWidgets import QWidget

from gui.tasks import submit
from flightradar.api import API
from flightradar.coordinates import Area, Point


class Map(QWebEngineView, QWidget):
    def __init__(self, parent):
        super().__init__(parent)
        self.app = parent
        self.map_page = MapPage()
        self.setPage(self.map_page)
        html_path = os.path.abspath(os.path.join(os.path.dirname(__file__),
                                                 'assets/map.html'))
        with open(html_path, encoding='utf-8') as source:
            html = source.read().replace('GOOGLE_MAPS_API_KEY', os.environ.get('GOOGLE_MAPS_API_KEY', ''))
        self.setHtml(html, QUrl.fromLocalFile(html_path))

        self.api = API()
        self.fetching = False

    def get_bounds_and_update_map(self):
        self.page().runJavaScript("getBounds()", self.update_map)

    def update_map(self, data: dict):
        if not data or self.fetching:
            return
        self.fetching = True
        area = Area(Point(data['south'], data['west']),
                    Point(data['north'], data['east']))
        def done(aircrafts):
            self.fetching = False
            self.app.manager.add_aircrafts(aircrafts)

        def failed(message):
            self.fetching = False
            self.app.show_error(message)

        submit(lambda: self.api.get_area(area), done, failed)

    def add_aircrafts(self, data: str) -> None:
        self.page().runJavaScript("addAircrafts({});".format(json.dumps(data)))

    def move_aircrafts(self):
        self.page().runJavaScript("moveAircrafts();")

    def focus_on_point(self, lat: float, lon: float):
        self.page().runJavaScript("moveMap({}, {});".format(lat, lon))


class MapPage(QWebEnginePage):
    def javaScriptConsoleMessage(self, level, msg, line, source):
        print('Message at line {}: {}'.format(line, msg))
