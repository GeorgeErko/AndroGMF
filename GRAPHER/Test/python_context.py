class _Context:
    def __init__(self, session_id):
        self.session_id = session_id
        self.active = True
        self.status = ""
        self._commands = 0
        self._log = []

    def _require_active(self):
        if not self.active:
            raise RuntimeError("Tool session is closed")

    def request_redraw(self):
        self._require_active()
        self._commands |= 2

    def finish(self):
        self._require_active()
        self._commands |= 4

    def cancel(self):
        self._require_active()
        self._commands |= 8

    def log(self, message):
        self._require_active()
        self._log.append(str(message))

    def drain(self):
        commands, self._commands = self._commands, 0
        return commands

    def take_log(self):
        text = "\n".join(self._log)
        self._log.clear()
        return text

    def invalidate(self):
        self.active = False
        self._commands = 0
        self._log.clear()


def _dispatch(tool, name, event, ctx):
    import traceback
    try:
        callback = getattr(tool, name, None)
        return bool(callback(event, ctx)) if callback is not None else False
    except Exception:
        raise RuntimeError(traceback.format_exc()) from None
