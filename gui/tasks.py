"""Network work runs off the GUI thread; callbacks return through Qt signals."""
from PyQt5.QtCore import QObject, QRunnable, QThreadPool, pyqtSignal, pyqtSlot


class Signals(QObject):
    done = pyqtSignal(object)
    failed = pyqtSignal(str)


class Task(QRunnable):
    def __init__(self, work, done, failed):
        super().__init__()
        self.work = work
        self.signals = Signals()
        self.signals.done.connect(done)
        self.signals.failed.connect(failed)

    @pyqtSlot()
    def run(self):
        try:
            self.signals.done.emit(self.work())
        except Exception as error:
            self.signals.failed.emit(str(error))


def submit(work, done, failed):
    QThreadPool.globalInstance().start(Task(work, done, failed))
