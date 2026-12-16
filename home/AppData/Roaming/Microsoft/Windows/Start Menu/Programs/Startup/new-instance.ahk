#Requires AutoHotkey v2.0
#SingleInstance Force

; Win+Shift+N: start a new instance of the active window's program,
; like middle-clicking its button in the taskbar.

#+n:: {
    hwnd := WinActive("A")
    if !hwnd
        return
    ; Desktop and taskbar belong to explorer.exe too, but have no "new window"
    if WinActive("ahk_class Progman") || WinActive("ahk_class WorkerW") || WinActive("ahk_class Shell_TrayWnd")
        return

    try exe := WinGetProcessPath(hwnd)
    catch
        return
    SplitPath(exe, &exeName, &exeDir)

    ; Store apps (window hosted by ApplicationFrameHost or exe under WindowsApps)
    ; cannot be started by path: launch them by their AppUserModelID like the taskbar does.
    if (exeName = "ApplicationFrameHost.exe" || InStr(exe, "\WindowsApps\")) {
        if (aumid := GetWindowAUMID(hwnd))
            Run("explorer.exe shell:AppsFolder\" aumid)
        return
    }

    Run('"' exe '"', exeDir)
}

; Reads System.AppUserModel.ID from the window's property store ("" if not set).
GetWindowAUMID(hwnd) {
    static IID_IPropertyStore := GuidBuffer("{886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99}")
    if DllCall("shell32\SHGetPropertyStoreForWindow", "Ptr", hwnd, "Ptr", IID_IPropertyStore, "Ptr*", &store := 0) != 0
        return ""

    key := Buffer(20)  ; PROPERTYKEY: GUID + pid
    DllCall("ole32\CLSIDFromString", "WStr", "{9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3}", "Ptr", key)
    NumPut("UInt", 5, key, 16)

    aumid := ""
    pv := Buffer(24, 0)  ; PROPVARIANT
    try {
        ComCall(5, store, "Ptr", key, "Ptr", pv)  ; IPropertyStore::GetValue
        if (NumGet(pv, 0, "UShort") = 31)  ; VT_LPWSTR
            aumid := StrGet(NumGet(pv, 8, "Ptr"))
        DllCall("ole32\PropVariantClear", "Ptr", pv)
    }
    ObjRelease(store)
    return aumid
}

GuidBuffer(str) {
    buf := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", str, "Ptr", buf)
    return buf
}
