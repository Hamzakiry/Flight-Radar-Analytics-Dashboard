from PyQt5.QtCore import QObject, QTimer, pyqtSlot
from gui.tasks import submit


class AircraftManager(QObject):
    def __init__(self, program, initial_position):
        super().__init__(program)
        self.app = program
        self.initial_position = initial_position
        self.active = False
        self.detail_request = 0
        self.move_timer = QTimer(self)
        self.move_timer.timeout.connect(self.app.map.move_aircrafts)
        self.fetch_timer = QTimer(self)
        self.fetch_timer.timeout.connect(self.paint_aircrafts)

    @pyqtSlot(name='paintAircrafts')
    def paint_aircrafts(self):
        self.app.map.get_bounds_and_update_map()

    def add_aircrafts(self, data):
        # New observations replace estimated positions; speeds stay in knots.
        self.app.map.add_aircrafts(data)

    @pyqtSlot(name='startService')
    def start_service(self):
        if self.active:
            return
        self.active = True
        self.move_timer.start(1000)
        self.fetch_timer.start(15000)
        if self.initial_position:
            self.app.map.focus_on_point(*self.initial_position)
        self.paint_aircrafts()

    def stop_moves_thread(self):
        self.active = False
        self.move_timer.stop()
        self.fetch_timer.stop()
        self.detail_request += 1

    @pyqtSlot(str, name='handleClick')
    def show_flight_details(self, flight_id):
        self.detail_request += 1
        request = self.detail_request

        def done(flight):
            if self.active and request == self.detail_request:
                self.app.set_info(flight)

        submit(lambda: self.app.api.get_flight(flight_id), done, self.app.show_error)
