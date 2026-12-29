#pragma once
#include <windows.h>
#include <flutter/binary_messenger.h>

void RegisterNotificationSettings(flutter::BinaryMessenger* messenger, HWND window);
