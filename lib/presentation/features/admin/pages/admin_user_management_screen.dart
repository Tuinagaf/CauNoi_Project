import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../common_widgets/cau_noi_widgets.dart';
import '../providers/admin_provider.dart';
import '../widgets/user_list_item.dart';

class AdminUserManagementScreen extends ConsumerStatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  ConsumerState<AdminUserManagementScreen> createState() =>
      _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState
    extends ConsumerState<AdminUserManagementScreen> {
  String _searchQuery = '';
  String _filterStatus = 'Tất cả';
  String _filterRole = 'Tất cả vai trò';

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(allUsersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: const InputDecoration(
                  hintText: 'Tìm kiếm theo tên, email...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('Tất cả'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Hoạt động'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Bị khoá'),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _filterRole,
                          isDense: true,
                          items: ['Tất cả vai trò', 'Admin', 'Player']
                              .map((r) => DropdownMenuItem(
                                    value: r,
                                    child: Text(
                                      r,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _filterRole = val);
                          },
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Result Count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: [
              const Text(
                'Hiển thị ',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              usersAsync.when(
                data: (users) {
                  final filtered = _filterUsers(users);
                  return Text(
                    '${filtered.length} / ${users.length} người dùng',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  );
                },
                loading: () => const Text('...'),
                error: (_, __) => const Text('0'),
              ),
            ],
          ),
        ),

        Expanded(
          child: usersAsync.when(
            data: (users) {
              final filteredUsers = _filterUsers(users);
              if (filteredUsers.isEmpty) {
                return const Center(
                  child: Text(
                    'Không tìm thấy người dùng nào',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                itemCount: filteredUsers.length,
                itemBuilder: (context, index) =>
                    UserListItem(userData: filteredUsers[index]),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Lỗi: $e')),
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _filterUsers(List<Map<String, dynamic>> users) {
    return users.where((u) {
      final nameMatch = (u['full_name'] ?? '')
          .toString()
          .toLowerCase()
          .contains(_searchQuery.toLowerCase());
      final emailMatch = (u['email'] ?? '')
          .toString()
          .toLowerCase()
          .contains(_searchQuery.toLowerCase());

      bool statusMatch = true;
      if (_filterStatus == 'Hoạt động') {
        statusMatch = (u['is_locked'] ?? false) == false;
      }
      if (_filterStatus == 'Bị khoá') {
        statusMatch = (u['is_locked'] ?? false) == true;
      }

      bool roleMatch = true;
      if (_filterRole != 'Tất cả vai trò') {
        roleMatch = (u['role'] ?? 'player').toString().toUpperCase() ==
            _filterRole.toUpperCase();
      }

      return (nameMatch || emailMatch) && statusMatch && roleMatch;
    }).toList();
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterStatus == label;
    return GestureDetector(
      onTap: () => setState(() => _filterStatus = label),
      child: CauNoiPill(
        label: label,
        backgroundColor: isSelected ? AppColors.primary : AppColors.primarySoft,
        textColor: isSelected ? Colors.white : AppColors.primary,
      ),
    );
  }
}
