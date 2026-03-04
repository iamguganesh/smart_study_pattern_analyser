#ifndef WINDOWS_USAGE_STATS_PLUGIN_H_
#define WINDOWS_USAGE_STATS_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <windows.h>
#include <psapi.h>
#include <tlhelp32.h>
#include <map>
#include <memory>
#include <string>
#include <vector>

namespace windows_usage_stats {

class WindowsUsageStatsPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  WindowsUsageStatsPlugin(std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel);
  virtual ~WindowsUsageStatsPlugin();

  // Disallow copy and assign.
  WindowsUsageStatsPlugin(const WindowsUsageStatsPlugin&) = delete;
  WindowsUsageStatsPlugin& operator=(const WindowsUsageStatsPlugin&) = delete;

 private:
  // Handle method calls from Flutter
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // Get the currently active foreground window's process name
  std::string GetCurrentForegroundApp();

  // Get list of running applications
  flutter::EncodableList GetInstalledApps();

  // Get friendly application name from process name or path
  std::string GetAppName(const std::string& process_name);

  // Get executable path from process ID
  std::string GetProcessPath(DWORD process_id);

  // Extract friendly name from executable path
  std::string ExtractFriendlyName(const std::string& exe_path);

  // Check if a process is a user application (not system process)
  bool IsUserApplication(DWORD process_id);

  // Get window title for a given window handle
  std::string GetWindowTitle(HWND hwnd);

  // App blocking methods
  // Get list of currently running processes
  flutter::EncodableList GetRunningProcesses();
  
  // Terminate a process by its executable name
  bool TerminateProcessByName(const std::string& process_name);
  
  // Block all apps except those in the whitelist
  void BlockNonWhitelistedApps(const flutter::EncodableList& whitelist);
  
  // Block only the specified apps (blacklist approach)
  void BlockSpecifiedApps(const flutter::EncodableList& blacklist);
  
  // Stop all app blocking
  void StopAppBlocking();

  // Member variables for app blocking
  std::vector<std::string> whitelist_apps_;
  std::vector<std::string> blocked_apps_;
  bool blocking_active_ = false;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

}  // namespace windows_usage_stats

#endif  // WINDOWS_USAGE_STATS_PLUGIN_H_
