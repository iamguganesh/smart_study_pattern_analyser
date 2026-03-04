import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/allowed_app_model.dart';
import '../../data/repositories/allowed_app_repository.dart';
import '../../platform/usage_stats_channel.dart';

class AllowedAppsScreen extends ConsumerStatefulWidget {
  const AllowedAppsScreen({super.key});

  @override
  ConsumerState<AllowedAppsScreen> createState() => _AllowedAppsScreenState();
}

class _AllowedAppsScreenState extends ConsumerState<AllowedAppsScreen> {
  final AllowedAppRepository _repository = AllowedAppRepository();
  final UsageStatsChannel _usageStatsChannel = UsageStatsChannel();
  
  List<Map<String, dynamic>> _installedApps = [];
  Set<String> _selectedApps = {};
  bool _isLoading = true;
  String _searchQuery = '';
  
  @override
  void initState() {
    super.initState();
    _loadApps();
  }
  
  Future<void> _loadApps() async {
    setState(() => _isLoading = true);
    
    try {
      print('AllowedAppsScreen: Loading apps...');
      
      // Get installed/running apps from Windows
      final installedApps = await _usageStatsChannel.getInstalledApps();
      print('AllowedAppsScreen: Got ${installedApps.length} apps from platform channel');
      
      // Get existing allowed apps from database
      final allowedApps = await _repository.getAllowedApps();
      final allowedPackageNames = allowedApps.map((app) => app.packageName).toSet();
      
      setState(() {
        _installedApps = installedApps;
        _selectedApps = allowedPackageNames;
        _isLoading = false;
      });
      
      print('AllowedAppsScreen: Loaded ${_installedApps.length} apps successfully');
    } catch (e) {
      print('AllowedAppsScreen: Error loading apps: $e');
      
      // Even on error, try to show mock data
      try {
        final mockApps = [
          {'packageName': 'Chrome', 'appName': 'Google Chrome'},
          {'packageName': 'Code', 'appName': 'Visual Studio Code'},
          {'packageName': 'Discord', 'appName': 'Discord'},
          {'packageName': 'Spotify', 'appName': 'Spotify'},
          {'packageName': 'Notion', 'appName': 'Notion'},
          {'packageName': 'WINWORD', 'appName': 'Microsoft Word'},
        ];
        
        setState(() {
          _installedApps = mockApps;
          _isLoading = false;
        });
        
        print('AllowedAppsScreen: Using fallback mock data with ${mockApps.length} apps');
      } catch (e2) {
        print('AllowedAppsScreen: Even mock data failed: $e2');
        setState(() => _isLoading = false);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading apps: $e. Showing sample apps.')),
        );
      }
    }
  }
  
  Future<void> _saveAllowedApps() async {
    try {
      // Clear existing allowed apps
      await _repository.clearAllAllowedApps();
      
      // Add selected apps to database
      for (final appData in _installedApps) {
        final packageName = appData['packageName'] as String;
        if (_selectedApps.contains(packageName)) {
          final app = AllowedAppModel(
            appName: appData['appName'] as String,
            packageName: packageName,
            executablePath: appData['executablePath'] as String?,
            isAllowed: true,
          );
          await _repository.addAllowedApp(app);
        }
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved ${_selectedApps.length} allowed apps'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving apps: $e')),
        );
      }
    }
  }
  
  List<Map<String, dynamic>> get _filteredApps {
    if (_searchQuery.isEmpty) return _installedApps;
    
    return _installedApps.where((app) {
      final appName = (app['appName'] as String).toLowerCase();
      return appName.contains(_searchQuery.toLowerCase());
    }).toList();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Allowed Apps'),
        actions: [
          TextButton.icon(
            onPressed: _saveAllowedApps,
            icon: const Icon(Icons.save),
            label: const Text('Save'),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Select apps you want to ACCESS during study sessions. All other apps will be blocked.',
                    style: TextStyle(color: Colors.blue.shade900),
                  ),
                ),
              ],
            ),
          ),
          
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search apps...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),
          
          // Selection summary
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_selectedApps.length} apps selected',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      if (_selectedApps.length == _installedApps.length) {
                        _selectedApps.clear();
                      } else {
                        _selectedApps = _installedApps
                            .map((app) => app['packageName'] as String)
                            .toSet();
                      }
                    });
                  },
                  child: Text(
                    _selectedApps.length == _installedApps.length
                        ? 'Deselect All'
                        : 'Select All',
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(),
          
          // App list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredApps.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.apps, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'No apps found'
                                  : 'No apps match your search',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredApps.length,
                        itemBuilder: (context, index) {
                          final app = _filteredApps[index];
                          final packageName = app['packageName'] as String;
                          final appName = app['appName'] as String;
                          final isSelected = _selectedApps.contains(packageName);
                          
                          return CheckboxListTile(
                            value: isSelected,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedApps.add(packageName);
                                } else {
                                  _selectedApps.remove(packageName);
                                }
                              });
                            },
                            title: Text(appName),
                            subtitle: Text(
                              packageName,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            secondary: CircleAvatar(
                              backgroundColor: isSelected
                                  ? Colors.green.shade100
                                  : Colors.grey.shade200,
                              child: Icon(
                                Icons.apps,
                                color: isSelected
                                    ? Colors.green.shade700
                                    : Colors.grey.shade600,
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
