-- Noctalia plugin API surface used by this widget.

type AsyncResult = {
    exitCode: number,
    stdout: string,
    stderr: string,
}

declare noctalia: {
    readFile: (path: string) -> string?,
    runAsync: (command: string, callback: (result: AsyncResult) -> ()) -> (),
    notify: (title: string, body: string?) -> (),
    notifyError: (title: string, body: string?) -> (),
    setUpdateInterval: (milliseconds: number) -> (),
    string: {
        trim: (value: string) -> string,
    },
}

declare barWidget: {
    setGlyph: (glyph: string) -> (),
    setGlyphColor: (color: string) -> (),
    setTooltip: (text: string) -> (),
}
