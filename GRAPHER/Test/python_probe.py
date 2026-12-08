class Tool:
    def on_activate(self, event, ctx):
        ctx.status = "Python tool: click; Esc to finish; E to test exception"
        ctx.log(f"activated session {ctx.session_id}")

    def on_mouse_down(self, event, ctx):
        ctx.log(f"mouse_down world=({event['world_x']:.3f}, {event['world_y']:.3f})")
        ctx.request_redraw()
        return True

    def on_mouse_move(self, event, ctx):
        ctx.status = f"x={event['world_x']:.3f} y={event['world_y']:.3f}"

    def on_key_down(self, event, ctx):
        if event["key"] == 27:
            ctx.log("Escape: finish")
            ctx.finish()
            return True
        if event["key"] == 69 or event["char"].lower() == "e":
            raise RuntimeError("Expected Python hook test exception")

    def on_cancel(self, event, ctx):
        ctx.log("cancelled")

    def on_deactivate(self, event, ctx):
        ctx.log("deactivated")
