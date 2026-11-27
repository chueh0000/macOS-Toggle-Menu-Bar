use framework "Foundation"
use scripting additions

set defaults to current application's NSUserDefaults's standardUserDefaults()
set globalDomain to (defaults's persistentDomainForName:(current application's NSGlobalDomain))'s mutableCopy()

set currentVal to (globalDomain's objectForKey:"AppleMenuBarVisibleInFullscreen")
if currentVal is missing value then
	set isVisibleInFullscreen to false
else
	set isVisibleInFullscreen to currentVal as boolean
end if

-- Toggle between "Never" (true) and "In Full Screen Only" (false)
globalDomain's setObject:(not isVisibleInFullscreen) forKey:"AppleMenuBarVisibleInFullscreen"
globalDomain's setObject:false forKey:"_HIHideMenuBar"
defaults's setPersistentDomain:globalDomain forName:(current application's NSGlobalDomain)
defaults's synchronize()

-- Notify WindowServer / MenuBarAgent immediately
set dnc to current application's NSDistributedNotificationCenter's defaultCenter()
dnc's postNotificationName:"AppleInterfaceFullScreenMenuBarVisibilityChangedNotification" object:(missing value) userInfo:(missing value) deliverImmediately:true
