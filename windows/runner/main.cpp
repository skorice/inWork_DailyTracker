#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <propkey.h>
#include <propvarutil.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <propsys.h>

#include <string>
#include <vector>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Must match NotificationService._windowsAppUserModelId in Dart.
constexpr wchar_t kAppUserModelId[] = L"com.example.dailytracker";

// Creates or updates a Start Menu shortcut carrying the AppUserModelID.
// This is required by Windows for toast notifications from unpackaged desktop apps.
HRESULT CreateOrUpdateStartMenuShortcut() {
  PWSTR programsPath = nullptr;
  HRESULT hr = SHGetKnownFolderPath(
      FOLDERID_Programs, KF_FLAG_CREATE, nullptr, &programsPath);
  if (FAILED(hr)) {
    return hr;
  }

  std::wstring shortcutPath(programsPath);
  CoTaskMemFree(programsPath);
  shortcutPath += L"\\DailyTracker.lnk";

  wchar_t executablePath[MAX_PATH] = {};
  const DWORD pathLength = GetModuleFileNameW(
      nullptr, executablePath, ARRAYSIZE(executablePath));
  if (pathLength == 0) {
    return HRESULT_FROM_WIN32(GetLastError());
  }
  if (pathLength >= ARRAYSIZE(executablePath)) {
    return HRESULT_FROM_WIN32(ERROR_INSUFFICIENT_BUFFER);
  }

  IShellLinkW* shellLink = nullptr;
  hr = CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER,
                        IID_PPV_ARGS(&shellLink));
  if (FAILED(hr)) {
    return hr;
  }

  hr = shellLink->SetPath(executablePath);

  if (SUCCEEDED(hr)) {
    std::wstring workingDirectory(executablePath);
    const size_t lastSlash = workingDirectory.find_last_of(L"\\/");
    if (lastSlash != std::wstring::npos) {
      workingDirectory.resize(lastSlash);
      hr = shellLink->SetWorkingDirectory(workingDirectory.c_str());
    }
  }

  IPropertyStore* propertyStore = nullptr;
  if (SUCCEEDED(hr)) {
    hr = shellLink->QueryInterface(IID_PPV_ARGS(&propertyStore));
  }

  PROPVARIANT appIdProperty;
  PropVariantInit(&appIdProperty);

  if (SUCCEEDED(hr)) {
    hr = InitPropVariantFromString(kAppUserModelId, &appIdProperty);
  }
  if (SUCCEEDED(hr)) {
    hr = propertyStore->SetValue(PKEY_AppUserModel_ID, appIdProperty);
  }
  if (SUCCEEDED(hr)) {
    hr = propertyStore->Commit();
  }

  PropVariantClear(&appIdProperty);
  if (propertyStore != nullptr) {
    propertyStore->Release();
  }

  if (SUCCEEDED(hr)) {
    IPersistFile* persistFile = nullptr;
    hr = shellLink->QueryInterface(IID_PPV_ARGS(&persistFile));
    if (SUCCEEDED(hr)) {
      hr = persistFile->Save(shortcutPath.c_str(), TRUE);
      persistFile->Release();
    }
  }

  shellLink->Release();
  return hr;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t* command_line, _In_ int show_command) {
  // Set the process identity before creating the Flutter window or showing UI.
  const HRESULT appIdResult =
      SetCurrentProcessExplicitAppUserModelID(kAppUserModelId);
  if (FAILED(appIdResult)) {
    OutputDebugStringW(
        L"DailyTracker: failed to set the process AppUserModelID.\n");
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  // Register this unpackaged desktop app in the current user's Start Menu.
  // Windows uses this shortcut's AppUserModelID to identify toast notifications.
  const HRESULT shortcutResult = CreateOrUpdateStartMenuShortcut();
  if (FAILED(shortcutResult)) {
    OutputDebugStringW(
        L"DailyTracker: failed to create/update the Start Menu shortcut.\n");
  }

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"dailytracker", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
