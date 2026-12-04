#Include "%A_LineFile%\..\nm_OCR.ahk"

nm_InventorySearch(item, direction:="down", prescroll:=0, prescrolldir:="", scrolltoend:=1, max:=70){ ;~ item: string of item; direction: down or up; prescroll: number of scrolls before direction switch; prescrolldir: direction to prescroll, set blank for same as direction; scrolltoend: set 0 to omit scrolling to top/bottom after prescrolls; max: number of scrolls in total
	nm_OpenMenu("itemmenu")

	if !(hwnd := GetRobloxHWND())
		return 0 ; no roblox
	ActivateRoblox()
	offsetY := GetYOffset(hwnd)

	if !nm_InventoryWaitReady(hwnd, offsetY)
		return 0

	; search inventory
	found := 0, y := 0
	Loop max
	{
		ActivateRoblox()
		if ((y := nm_InventoryLocate(item, hwnd, offsetY)) != "") {
			found := 1
			break ; item found
		}
		GetRobloxClientPos(hwnd)

		switch A_Index
		{
			case (prescroll+1): ; scroll entire inventory on (prescroll+1)th search
			if (scrolltoend = 1)
			{
				Loop 100
				{
					SendEvent "{Click " windowX+30 " " windowY+offsetY+200 " 0}"
					SendInput "{Wheel" ((direction = "down") ? "Up" : "Down") "}"
					Sleep 50
				}
			}
			default: ; scroll once
			SendEvent "{Click " windowX+30 " " windowY+offsetY+200 " 0}"
			SendInput "{Wheel" ((A_Index <= prescroll) ? (prescrolldir ? ((prescrolldir = "Down") ? "Down" : "Up") : ((direction = "down") ? "Down" : "Up")) : ((direction = "down") ? "Down" : "Up")) "}"
			Sleep 50
		}
		Sleep 500 ; wait for scroll to finish
	}
	if !found
		nm_InventoryDumpFail(item, hwnd, offsetY)
	return (found ? [30, y+190] : 0)
}

nm_InventoryDumpFail(item, hwnd, offsetY) {
	static last := -60001
	if (A_TickCount - last < 60000)
		return
	last := A_TickCount
	try {
		global nm_OCR_LastInventoryResult
		pBM := nm_InventoryCapture(hwnd, offsetY)
		nm_OCR_ReadInventory(pBM)
		nm_OCR_SaveDebug(pBM, nm_OCR_LastInventoryResult, "inventory_fail")
		FileAppend "Looking for: " item " (names tried: " nm_OCR_ItemNamesText(item) ")`n", nm_OCR_RootDir() "\tools\OCR_debug\inventory_fail.txt"
		Gdip_DisposeImage(pBM)
	}
}
nm_OCR_ItemNamesText(item) {
	s := ""
	for n in nm_OCR_ItemNames(item)
		s .= (s ? ", " : "") n
	return s
}

nm_InventoryCapture(hwnd, offsetY) {
	GetRobloxClientPos(hwnd)
	nm_InventoryMouseAway()
	return Gdip_BitmapFromScreen(windowX "|" windowY+offsetY+150 "|306|" Max(40, windowHeight-offsetY-150))
}

nm_InventoryLocate(item, hwnd, offsetY) {
	pBMScreen := nm_InventoryCapture(hwnd, offsetY)
	y := nm_OCRFindItem(pBMScreen, item)
	Gdip_DisposeImage(pBMScreen)
	return y
}

nm_InventoryWaitReady(hwnd, offsetY, tries:=20) {
	Loop tries
	{
		pBMScreen := nm_InventoryCapture(hwnd, offsetY)
		ready := nm_OCRHasText(pBMScreen)
		Gdip_DisposeImage(pBMScreen)
		if ready
			return 1
		Sleep 100
	}
	return 0
}

nm_InventoryMouseAway() {
	GetRobloxClientPos()
	CoordMode "Mouse", "Screen"
	MouseGetPos &mx, &my
	if (mx >= windowX - 5) && (mx < windowX + 330) {
		MouseMove windowX + 350, my, 0
		Sleep 120
	}
}
