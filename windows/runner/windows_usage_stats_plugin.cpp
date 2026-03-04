#include "windows_usage_stats_plugin.h"

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <shlwapi.h>
#include <algorithm>
#include <cwctype>
#include <codecvt>
#include <locale>
#include <sstream>

#pragma comment(lib, "Psapi.lib")
#pragma comment(lib, "Shlwapi.lib")

namespace windows_usage_stats {

namespace {
  const char kChannelName[] = "com.focusmind/usage_stats";
  const char kGetCurrentForegroundApp[] = "getCurrentForegroundApp";
  const char kGetInstalledApps[] = "getInstalledApps";
  const char kGetAppName[] = "getAppName";
  const char kRequestPermission[] = "requestPermission";
  const char kHasPermission[] = "hasPermission";
  const char kGetUsageStats[] = "getUsageStats";

  // Convert wide string to UTF-8 string
  std::string WideToUtf8(const std::wstring& wide_string) {
    if (wide_string.empty()) return std::string();
    
    int size_needed = WideCharToMultiByte(CP_UTF8, 0, &wide_string[0], 
                                          (int)wide_string.size(), NULL, 0, NULL, NULL);
    std::string utf8_string(size_needed, 0);
    WideCharToMultiByte(CP_UTF8, 0, &wide_string[0], (int)wide_string.size(), 
                        &utf8_string[0], size_needed, NULL, NULL);
    return utf8_string;
  }

  // Convert UTF-8 string to wide string
  std::wstring Utf8ToWide(const std::string& utf8_string) {
    if (utf8_string.empty()) return std::wstring();
    
    int size_needed = MultiByteToWideChar(CP_UTF8, 0, &utf8_string[0], 
                                          (int)utf8_string.size(), NULL, 0);
    std::wstring wide_string(size_needed, 0);
    MultiByteToWideChar(CP_UTF8, 0, &utf8_string[0], (int)utf8_string.size(), 
                        &wide_string[0], size_needed);
    return wide_string;
  }
}

// static
void WindowsUsageStatsPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      registrar->messenger(), kChannelName,
      &flutter::StandardMethodCodec::GetInstance());

  auto plugin = std::make_unique<WindowsUsageStatsPlugin>(std::move(channel));

  plugin->channel_->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto& call, auto result) {
        plugin_pointer->HandleMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

WindowsUsageStatsPlugin::WindowsUsageStatsPlugin(
    std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel)
    : channel_(std::move(channel)) {}

WindowsUsageStatsPlugin::~WindowsUsageStatsPlugin() {}

void WindowsUsageStatsPlugin::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  
  const std::string& method_name = method_call.method_name();

  if (method_name == kRequestPermission || method_name == kHasPermission) {
    // Windows doesn't require special permissions for process enumeration
    result->Success(flutter::EncodableValue(true));
  } 
  else if (method_name == kGetCurrentForegroundApp) {
    std::string app_name = GetCurrentForegroundApp();
    if (!app_name.empty()) {
      result->Success(flutter::EncodableValue(app_name));
    } else {
      result->Success(flutter::EncodableValue());
    }
  } 
  else if (method_name == kGetInstalledApps) {
    flutter::EncodableList apps = GetInstalledApps();
    result->Success(flutter::EncodableValue(apps));
  } 
  else if (method_name == kGetAppName) {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (arguments) {
      auto package_name_it = arguments->find(flutter::EncodableValue("packageName"));
      if (package_name_it != arguments->end()) {
        std::string package_name = std::get<std::string>(package_name_it->second);
        std::string app_name = GetAppName(package_name);
        result->Success(flutter::EncodableValue(app_name));
        return;
      }
    }
    result->Error("INVALID_ARGUMENT", "packageName is required");
  }
  else if (method_name == kGetUsageStats) {
    // For Windows, we can't get historical usage stats without active monitoring
    // Return empty list - the app will need to track usage while running
    result->Success(flutter::EncodableValue(flutter::EncodableList()));
  }
  else if (method_name == "startAppBlocking") {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (arguments) {
      // Check for blocked apps first (blacklist approach)
      auto blocked_it = arguments->find(flutter::EncodableValue("blockedApps"));
      if (blocked_it == arguments->end()) {
          blocked_it = arguments->find(flutter::EncodableValue("blockedPackages"));
      }

      if (blocked_it != arguments->end()) {
        const auto* blacklist = std::get_if<flutter::EncodableList>(&blocked_it->second);
        if (blacklist && !blacklist->empty()) {
          BlockSpecifiedApps(*blacklist);
          result->Success(flutter::EncodableValue(true));
          return;
        }
      }

      // Fallback to whitelist approach
      auto whitelist_it = arguments->find(flutter::EncodableValue("allowedApps"));
      if (whitelist_it != arguments->end()) {
        const auto* whitelist = std::get_if<flutter::EncodableList>(&whitelist_it->second);
        if (whitelist) {
          BlockNonWhitelistedApps(*whitelist);
          result->Success(flutter::EncodableValue(true));
          return;
        }
      }
    }
    result->Error("INVALID_ARGUMENT", "No apps specified for blocking");
  }
  else if (method_name == "stopAppBlocking") {
    StopAppBlocking();
    result->Success(flutter::EncodableValue(true));
  }
  else if (method_name == "getRunningProcesses") {
    flutter::EncodableList processes = GetRunningProcesses();
    result->Success(flutter::EncodableValue(processes));
  }
  else if (method_name == "terminateProcess") {
    const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());
    if (arguments) {
      auto process_name_it = arguments->find(flutter::EncodableValue("processName"));
      if (process_name_it != arguments->end()) {
        std::string process_name = std::get<std::string>(process_name_it->second);
        bool success = TerminateProcessByName(process_name);
        result->Success(flutter::EncodableValue(success));
        return;
      }
    }
    result->Error("INVALID_ARGUMENT", "processName is required");
  }
  else {
    result->NotImplemented();
  }
}

std::string WindowsUsageStatsPlugin::GetCurrentForegroundApp() {
  HWND foreground_window = GetForegroundWindow();
  if (!foreground_window) {
    return "";
  }

  DWORD process_id;
  GetWindowThreadProcessId(foreground_window, &process_id);

  std::string process_path = GetProcessPath(process_id);
  if (process_path.empty()) {
    return "";
  }

  return ExtractFriendlyName(process_path);
}

flutter::EncodableList WindowsUsageStatsPlugin::GetInstalledApps() {
  flutter::EncodableList apps;
  std::map<std::string, bool> seen_apps;  // Deduplicate by process name

  DWORD processes[1024], bytes_needed, process_count;
  if (!EnumProcesses(processes, sizeof(processes), &bytes_needed)) {
    return apps;
  }

  process_count = bytes_needed / sizeof(DWORD);

  for (unsigned int i = 0; i < process_count; i++) {
    if (processes[i] == 0) continue;

    if (IsUserApplication(processes[i])) {
      std::string process_path = GetProcessPath(processes[i]);
      if (!process_path.empty()) {
        std::string friendly_name = ExtractFriendlyName(process_path);
        
        // Deduplicate
        if (seen_apps.find(friendly_name) == seen_apps.end()) {
          seen_apps[friendly_name] = true;

          flutter::EncodableMap app_info;
          app_info[flutter::EncodableValue("packageName")] = 
              flutter::EncodableValue(friendly_name);
          app_info[flutter::EncodableValue("appName")] = 
              flutter::EncodableValue(friendly_name);
          
          apps.push_back(flutter::EncodableValue(app_info));
        }
      }
    }
  }

  return apps;
}

std::string WindowsUsageStatsPlugin::GetAppName(const std::string& process_name) {
  // For Windows, process_name is already the friendly name
  return process_name;
}

std::string WindowsUsageStatsPlugin::GetProcessPath(DWORD process_id) {
  HANDLE process_handle = OpenProcess(
      PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, FALSE, process_id);
  
  if (!process_handle) {
    return "";
  }

  wchar_t exe_path[MAX_PATH];
  DWORD path_size = MAX_PATH;
  
  if (QueryFullProcessImageNameW(process_handle, 0, exe_path, &path_size)) {
    CloseHandle(process_handle);
    return WideToUtf8(std::wstring(exe_path));
  }

  CloseHandle(process_handle);
  return "";
}

std::string WindowsUsageStatsPlugin::ExtractFriendlyName(const std::string& exe_path) {
  if (exe_path.empty()) {
    return "";
  }

  // Extract filename from path
  size_t last_slash = exe_path.find_last_of("\\/");
  std::string filename = (last_slash != std::string::npos) 
      ? exe_path.substr(last_slash + 1) 
      : exe_path;

  // Remove .exe extension
  size_t dot_pos = filename.find_last_of('.');
  if (dot_pos != std::string::npos) {
    filename = filename.substr(0, dot_pos);
  }

  // Capitalize first letter
  if (!filename.empty() && filename[0] >= 'a' && filename[0] <= 'z') {
    filename[0] = static_cast<char>(filename[0] - 32);
  }

  return filename;
}

bool WindowsUsageStatsPlugin::IsUserApplication(DWORD process_id) {
  // Skip system processes
  if (process_id == 0 || process_id == 4) {
    return false;
  }

  HANDLE process_handle = OpenProcess(
      PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, FALSE, process_id);
  
  if (!process_handle) {
    return false;
  }

  wchar_t exe_path[MAX_PATH];
  DWORD path_size = MAX_PATH;
  
  bool is_user_app = false;
  if (QueryFullProcessImageNameW(process_handle, 0, exe_path, &path_size)) {
    std::wstring path_lower(exe_path);
    std::transform(path_lower.begin(), path_lower.end(), path_lower.begin(), [](wchar_t c){ return static_cast<wchar_t>(std::towlower(c)); });

    // Filter out system directories
    if (path_lower.find(L"\\windows\\") == std::wstring::npos &&
        path_lower.find(L"\\system32\\") == std::wstring::npos &&
        path_lower.find(L"\\syswow64\\") == std::wstring::npos) {
      is_user_app = true;
    }
  }

  CloseHandle(process_handle);
  return is_user_app;
}

std::string WindowsUsageStatsPlugin::GetWindowTitle(HWND hwnd) {
  wchar_t title[256];
  GetWindowTextW(hwnd, title, sizeof(title) / sizeof(wchar_t));
  return WideToUtf8(std::wstring(title));
}

flutter::EncodableList WindowsUsageStatsPlugin::GetRunningProcesses() {
  flutter::EncodableList processes;
  std::map<std::string, bool> seen_processes;

  DWORD process_ids[1024], bytes_needed, process_count;
  if (!EnumProcesses(process_ids, sizeof(process_ids), &bytes_needed)) {
    return processes;
  }

  process_count = bytes_needed / sizeof(DWORD);

  for (unsigned int i = 0; i < process_count; i++) {
    if (process_ids[i] == 0) continue;

    if (IsUserApplication(process_ids[i])) {
      std::string process_path = GetProcessPath(process_ids[i]);
      if (!process_path.empty()) {
        std::string friendly_name = ExtractFriendlyName(process_path);
        
        // Deduplicate
        if (seen_processes.find(friendly_name) == seen_processes.end()) {
          seen_processes[friendly_name] = true;

          flutter::EncodableMap process_info;
          process_info[flutter::EncodableValue("processName")] = 
              flutter::EncodableValue(friendly_name);
          process_info[flutter::EncodableValue("processId")] = 
              flutter::EncodableValue(static_cast<int>(process_ids[i]));
          
          processes.push_back(flutter::EncodableValue(process_info));
        }
      }
    }
  }

  return processes;
}

bool WindowsUsageStatsPlugin::TerminateProcessByName(const std::string& process_name) {
  DWORD process_ids[1024], bytes_needed, process_count;
  if (!EnumProcesses(process_ids, sizeof(process_ids), &bytes_needed)) {
    return false;
  }

  process_count = bytes_needed / sizeof(DWORD);
  bool terminated_any = false;

  for (unsigned int i = 0; i < process_count; i++) {
    if (process_ids[i] == 0) continue;

    std::string process_path = GetProcessPath(process_ids[i]);
    if (!process_path.empty()) {
      std::string friendly_name = ExtractFriendlyName(process_path);
      
      // Case-insensitive comparison
      std::string process_name_lower = process_name;
      std::string friendly_name_lower = friendly_name;
      std::transform(process_name_lower.begin(), process_name_lower.end(), 
                     process_name_lower.begin(), [](unsigned char c){ return static_cast<char>(std::tolower(c)); });
      std::transform(friendly_name_lower.begin(), friendly_name_lower.end(), 
                     friendly_name_lower.begin(), [](unsigned char c){ return static_cast<char>(std::tolower(c)); });

      if (friendly_name_lower == process_name_lower) {
        HANDLE process_handle = OpenProcess(PROCESS_TERMINATE, FALSE, process_ids[i]);
        if (process_handle) {
          if (TerminateProcess(process_handle, 0)) {
            terminated_any = true;
          }
          CloseHandle(process_handle);
        }
      }
    }
  }

  return terminated_any;
}

void WindowsUsageStatsPlugin::BlockNonWhitelistedApps(const flutter::EncodableList& whitelist) {
  whitelist_apps_.clear();
  blocked_apps_.clear();

  // Convert whitelist to lowercase for case-insensitive comparison
  for (const auto& item : whitelist) {
    if (std::holds_alternative<std::string>(item)) {
      std::string app_name = std::get<std::string>(item);
      std::transform(app_name.begin(), app_name.end(), app_name.begin(), [](unsigned char c){ return static_cast<char>(std::tolower(c)); });
      whitelist_apps_.push_back(app_name);
    }
  }

  // CRITICAL SAFETY GUARD: Never terminate processes when the whitelist is empty.
  // An empty whitelist would cause every user application to be killed, including
  // this app itself. Require at least one entry before proceeding.
  if (whitelist_apps_.empty()) {
    return;
  }
  
  blocking_active_ = true;
  
  // Get current process ID to avoid killing ourselves
  DWORD current_pid = GetCurrentProcessId();

  // Immediately terminate non-whitelisted apps
  DWORD process_ids[1024], bytes_needed, process_count;
  if (EnumProcesses(process_ids, sizeof(process_ids), &bytes_needed)) {
    process_count = bytes_needed / sizeof(DWORD);

    for (unsigned int i = 0; i < process_count; i++) {
      if (process_ids[i] == 0 || process_ids[i] == current_pid) continue;

      if (IsUserApplication(process_ids[i])) {
        std::string process_path = GetProcessPath(process_ids[i]);
        if (!process_path.empty()) {
          std::string friendly_name = ExtractFriendlyName(process_path);
          
          // CRITICAL SAFETY CHECK: Never kill the app or common IDEs by default if whitelist is small/empty
          if (friendly_name.empty()) continue;
          
          std::string friendly_name_lower = friendly_name;
          std::transform(friendly_name_lower.begin(), friendly_name_lower.end(), 
                         friendly_name_lower.begin(), [](unsigned char c){ return static_cast<char>(std::tolower(c)); });

          // Always allow the app itself and some safety processes
          if (friendly_name_lower.find("focusmind") != std::string::npos ||
              friendly_name_lower.find("focus_mind") != std::string::npos ||
              friendly_name_lower.find("vscode") != std::string::npos ||
              friendly_name_lower.find("code") != std::string::npos ||
              friendly_name_lower.find("visualstudio") != std::string::npos) {
              continue;
          }

          // Check if app is in whitelist (using partial matching)
          bool is_whitelisted = false;
          for (const auto& allowed : whitelist_apps_) {
            // Check if the friendly name contains the allowed app name OR vice versa
            if (friendly_name_lower.find(allowed) != std::string::npos ||
                allowed.find(friendly_name_lower) != std::string::npos) {
              is_whitelisted = true;
              break;
            }
          }

          // Terminate if not whitelisted
          if (!is_whitelisted) {
            HANDLE process_handle = OpenProcess(PROCESS_TERMINATE, FALSE, process_ids[i]);
            if (process_handle) {
              TerminateProcess(process_handle, 0);
              CloseHandle(process_handle);
            }
          }
        }
      }
    }
  }
}

void WindowsUsageStatsPlugin::BlockSpecifiedApps(const flutter::EncodableList& blacklist) {
  blocked_apps_.clear();
  whitelist_apps_.clear();

  for (const auto& item : blacklist) {
    if (std::holds_alternative<std::string>(item)) {
      std::string app_name = std::get<std::string>(item);
      std::transform(app_name.begin(), app_name.end(), app_name.begin(), [](unsigned char c){ return static_cast<char>(std::tolower(c)); });
      blocked_apps_.push_back(app_name);
    }
  }

  blocking_active_ = true;
  DWORD current_pid = GetCurrentProcessId();

  DWORD process_ids[1024], bytes_needed, process_count;
  if (EnumProcesses(process_ids, sizeof(process_ids), &bytes_needed)) {
    process_count = bytes_needed / sizeof(DWORD);

    for (unsigned int i = 0; i < process_count; i++) {
      if (process_ids[i] == 0 || process_ids[i] == current_pid) continue;

      std::string process_path = GetProcessPath(process_ids[i]);
      if (!process_path.empty()) {
        std::string friendly_name = ExtractFriendlyName(process_path);
        if (friendly_name.empty()) continue;

        std::string friendly_name_lower = friendly_name;
        std::transform(friendly_name_lower.begin(), friendly_name_lower.end(), 
                       friendly_name_lower.begin(), [](unsigned char c){ return static_cast<char>(std::tolower(c)); });

        // Check if app is in blacklist
        bool is_blocked = false;
        for (const auto& blocked : blocked_apps_) {
          if (friendly_name_lower.find(blocked) != std::string::npos ||
              blocked.find(friendly_name_lower) != std::string::npos) {
            is_blocked = true;
            break;
          }
        }

        if (is_blocked) {
          HANDLE process_handle = OpenProcess(PROCESS_TERMINATE, FALSE, process_ids[i]);
          if (process_handle) {
            TerminateProcess(process_handle, 0);
            CloseHandle(process_handle);
          }
        }
      }
    }
  }
}

void WindowsUsageStatsPlugin::StopAppBlocking() {
  blocking_active_ = false;
  whitelist_apps_.clear();
  blocked_apps_.clear();
}

}  // namespace windows_usage_stats
