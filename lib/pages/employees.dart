import 'dart:math';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import '../model/store.dart';
import '../model/employees.dart';
import '../services/supabase_service.dart';

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

class EmployeesPage extends StatefulWidget {
  final Store store;

  const EmployeesPage({
    Key? key,
    required this.store,
  }) : super(key: key);

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  bool _isLoading = true;
  List<StoreEmployee> _storeEmployees = [];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);

    try {
      debugPrint('📋 Loading employees for store: ${widget.store.id}');
      final storeEmployees = await SupabaseService.getEmployeesForStore(widget.store.id);
      debugPrint('✅ Successfully loaded ${storeEmployees.length} employees');
      setState(() {
        _storeEmployees = storeEmployees;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to load employees: $e');
      debugPrint('Stack trace: $stackTrace');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load employees: $e')),
        );
      }
    }
  }

  void _showAddEmployeeDialog() {
    showDialog(
      context: context,
      builder: (context) => AddEmployeeDialog(store: widget.store),
    ).then((result) {
      if (result == true) {
        _loadEmployees();
      }
    });
  }

  void _showEmployeeDetails(StoreEmployee storeEmployee) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => EmployeeDetailsSheet(
        storeEmployee: storeEmployee,
        onDelete: () {
          Navigator.pop(context);
          _loadEmployees();
        },
        onEdit: () {
          Navigator.pop(context);
          _showEditEmployeeDialog(storeEmployee);
        },
        onStatusChange: () {
          Navigator.pop(context);
          _loadEmployees();
        },
      ),
    );
  }

  void _showEditEmployeeDialog(StoreEmployee storeEmployee) {
    showDialog(
      context: context,
      builder: (context) => AddEmployeeDialog(storeEmployee: storeEmployee),
    ).then((result) {
      if (result == true) {
        _loadEmployees();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        title: Text(
          'employees.title'.tr(),
          style: const TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A), size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Color(0xFF00C853), size: 24),
            onPressed: _showAddEmployeeDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _storeEmployees.isEmpty
              ? _buildEmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _storeEmployees.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final storeEmployee = _storeEmployees[index];
                    return InkWell(
                      onTap: () => _showEmployeeDetails(storeEmployee),
                      child: _buildEmployeeCard(storeEmployee),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'employees.no_employees'.tr(),
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'employees.add_first_employee'.tr(),
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade400,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddEmployeeDialog,
            icon: const Icon(Icons.add),
            label: Text('employees.add_employee'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard(StoreEmployee storeEmployee) {
    final isActive = storeEmployee.employee?.isActive ?? true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: isActive
                    ? const Color(0xFF00C853).withOpacity(0.1)
                    : Colors.grey.shade300,
                child: Text(
                  storeEmployee.displayName.isNotEmpty ? storeEmployee.displayName[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: isActive ? const Color(0xFF00C853) : Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            storeEmployee.displayName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isActive ? Colors.black : Colors.grey.shade600,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.green.shade100 : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isActive ? 'Active' : 'Inactive',
                            style: TextStyle(
                              fontSize: 10,
                              color: isActive ? Colors.green.shade800 : Colors.red.shade800,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Role: ${storeEmployee.role.value}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getRoleColor(storeEmployee.role).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  storeEmployee.role.value,
                  style: TextStyle(
                    fontSize: 12,
                    color: _getRoleColor(storeEmployee.role),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (storeEmployee.phone != null) ...[
            const SizedBox(height: 12),
            Text(
              storeEmployee.phone!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
          if (storeEmployee.username != null && storeEmployee.username!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Username: ${storeEmployee.username}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 16),
                  color: Colors.grey.shade500,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: storeEmployee.username!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Username copied to clipboard')),
                    );
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _getRoleColor(EmployeeRole role) {
    switch (role) {
      case EmployeeRole.owner:
        return Colors.purple;
      case EmployeeRole.manager:
        return Colors.blue;
      case EmployeeRole.cashier:
        return Colors.green;
      case EmployeeRole.staff:
        return Colors.orange;
    }
  }
}

// Add/Edit Employee Dialog
class AddEmployeeDialog extends StatefulWidget {
  final StoreEmployee? storeEmployee;
  final Store? store;

  const AddEmployeeDialog({Key? key, this.storeEmployee, this.store}) : super(key: key);

  @override
  State<AddEmployeeDialog> createState() => _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends State<AddEmployeeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();

  EmployeeRole _selectedRole = EmployeeRole.staff;

  @override
  void initState() {
    super.initState();

    if (widget.storeEmployee != null) {
      _selectedRole = widget.storeEmployee!.role;
      _fullNameController.text = widget.storeEmployee!.displayName;
      _phoneController.text = widget.storeEmployee!.phone ?? '';
    } else {
      // Add listener to generate username when full name changes
      _fullNameController.addListener(_generateUsername);
    }
  }

  @override
  void dispose() {
    _fullNameController.removeListener(_generateUsername);
    _fullNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _generateUsername() {
    final fullName = _fullNameController.text.trim();
    if (fullName.isNotEmpty) {
      final names = fullName.split(' ');
      final firstName = names[0].toLowerCase();

      // Generate unique code (4 characters)
      final randomCode = _generateRandomCode();

      // Create username: firstname + randomcode
      final username = '$firstName$randomCode';
      _usernameController.text = username;
    } else {
      _usernameController.clear();
    }
  }

  String _generateRandomCode() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(4, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  Future<void> _saveEmployee() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      if (widget.storeEmployee != null) {
        // Update existing store employee role
        debugPrint('📝 Updating employee role: ${widget.storeEmployee!.displayName}');
        await SupabaseService.updateStoreEmployee(
          storeEmployeeId: widget.storeEmployee!.id,
          role: _selectedRole,
        );
        debugPrint('✅ Employee role updated successfully: ${widget.storeEmployee!.displayName}');
      } else {
        // Add new employee to store
        if (widget.store == null) {
          debugPrint('❌ Failed to save employee: Store information not available');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Store information not available')),
            );
          }
          return;
        }

        // Add new employee and assign to store
        final fullName = _fullNameController.text.trim();
        final username = _usernameController.text.trim();
        final phone = _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim();
        final pin = _pinController.text.trim();

        debugPrint('➕ Creating new employee: $fullName');
        // TODO: Implement createEmployee in service with auth integration
        // For now, this will throw an error as expected
        final newEmployee = await SupabaseService.createEmployee(
          fullName: fullName,
          username: username,
          phone: phone,
          pin: pin,
        );

        debugPrint('✅ Employee created, now assigning to store with role: ${_selectedRole.value}');
        await SupabaseService.addEmployeeToStore(
          storeId: widget.store!.id,
          employeeId: newEmployee.id,
          role: _selectedRole,
        );
        debugPrint('✅ Employee added to store successfully: ${newEmployee.fullName}');
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Failed to save employee: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save employee: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 500,
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              Text(
                widget.storeEmployee != null
                    ? 'Edit Employee Role'
                    : 'Add New Employee',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              // Scrollable content
              Flexible(
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.storeEmployee != null) ...[
                          // Show current employee info when editing
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Employee: ${widget.storeEmployee!.displayName}',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                                if (widget.storeEmployee!.phone != null)
                                  Text('Phone: ${widget.storeEmployee!.phone}'),
                                const SizedBox(height: 8),
                                Text(
                                  'Current Role: ${widget.storeEmployee!.role.value}',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          // New employee form
                          TextFormField(
                            controller: _fullNameController,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter full name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _usernameController,
                            decoration: const InputDecoration(
                              labelText: 'Username (Auto-generated)',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              filled: true,
                              fillColor: Color(0xFFF5F5F5),
                            ),
                            readOnly: true,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Username is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _phoneController,
                            decoration: const InputDecoration(
                              labelText: 'Phone (optional)',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _pinController,
                            decoration: const InputDecoration(
                              labelText: 'PIN',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            keyboardType: TextInputType.number,
                            obscureText: true,
                            maxLength: 4,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter PIN';
                              }
                              if (value.length < 4) {
                                return 'PIN must be 4 digits';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Role selection (always shown)
                        DropdownButtonFormField<EmployeeRole>(
                          decoration: const InputDecoration(
                            labelText: 'Role',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          value: _selectedRole,
                          items: EmployeeRole.values.map((role) {
                            return DropdownMenuItem<EmployeeRole>(
                              value: role,
                              child: Text(role.value),
                            );
                          }).toList(),
                          onChanged: (role) {
                            if (role != null) {
                              setState(() => _selectedRole = role);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text('employees.cancel'.tr()),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _saveEmployee,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853),
                    ),
                    child: Text('employees.save'.tr()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Employee Details Bottom Sheet
class EmployeeDetailsSheet extends StatelessWidget {
  final StoreEmployee storeEmployee;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onStatusChange;

  const EmployeeDetailsSheet({
    Key? key,
    required this.storeEmployee,
    required this.onDelete,
    required this.onEdit,
    required this.onStatusChange,
  }) : super(key: key);

  Future<void> _removeEmployeeFromStore(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove Employee'),
        content: Text('Are you sure you want to remove ${storeEmployee.displayName} from this store?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('employees.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        debugPrint('🗑️ Removing employee from store: ${storeEmployee.displayName} (ID: ${storeEmployee.employeeId})');
        await SupabaseService.removeEmployeeFromStore(storeEmployee.id);
        debugPrint('✅ Employee removed from store successfully: ${storeEmployee.displayName}');
        onDelete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Employee removed from store successfully')),
          );
        }
      } catch (e, stackTrace) {
        debugPrint('❌ Failed to remove employee from store: $e');
        debugPrint('Stack trace: $stackTrace');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to remove employee from store: $e')),
          );
        }
      }
    }
  }

  Future<void> _toggleEmployeeStatus(BuildContext context) async {
    final isActive = storeEmployee.employee?.isActive ?? true;
    final action = isActive ? 'deactivate' : 'reactivate';
    final actionText = isActive ? 'deactivate' : 'reactivate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${actionText.capitalize()} Employee'),
        content: Text('Are you sure you want to $action ${storeEmployee.displayName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('employees.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: isActive ? Colors.orange : Colors.green,
            ),
            child: Text(actionText.capitalize()),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        if (isActive) {
          await SupabaseService.deactivateEmployee(storeEmployee.employeeId);
        } else {
          await SupabaseService.reactivateEmployee(storeEmployee.employeeId);
        }
        onStatusChange();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Employee ${action}d successfully')),
          );
        }
      } catch (e, stackTrace) {
        debugPrint('❌ Failed to $action employee: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to $action employee: $e')),
          );
        }
      }
    }
  }

  Future<void> _permanentlyDeleteEmployee(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permanently Delete Employee'),
        content: Text('Are you sure you want to permanently delete ${storeEmployee.displayName}? This action cannot be undone and will remove them from all stores.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('employees.cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await SupabaseService.permanentlyDeleteEmployee(storeEmployee.employeeId);
        onDelete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Employee permanently deleted')),
          );
        }
      } catch (e, stackTrace) {
        debugPrint('❌ Failed to permanently delete employee: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to permanently delete employee: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Employee Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Employee Details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                _buildDetailRow('Name', storeEmployee.displayName),
                const SizedBox(height: 12),
                _buildDetailRow('Role', storeEmployee.role.value),
                const SizedBox(height: 12),
                if (storeEmployee.username != null && storeEmployee.username!.isNotEmpty) ...[
                  _buildDetailRow('Username', storeEmployee.username),
                  const SizedBox(height: 12),
                ],
                if (storeEmployee.phone != null) ...[
                  _buildDetailRow('Phone', storeEmployee.phone ?? ''),
                  const SizedBox(height: 12),
                ],
                _buildDetailRow('Employee ID', storeEmployee.employeeId),
                const SizedBox(height: 12),
                _buildDetailRow('Added', storeEmployee.createdAt.toString().split(' ')[0]),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Action Buttons - First Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Role'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF00C853),
                    side: const BorderSide(color: Color(0xFF00C853)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _toggleEmployeeStatus(context),
                  icon: Icon(storeEmployee.employee?.isActive ?? true ? Icons.pause : Icons.play_arrow),
                  label: Text(storeEmployee.employee?.isActive ?? true ? 'Deactivate' : 'Reactivate'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: storeEmployee.employee?.isActive ?? true ? Colors.orange : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Action Buttons - Second Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _removeEmployeeFromStore(context),
                  icon: const Icon(Icons.remove_circle),
                  label: const Text('Remove from Store'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _permanentlyDeleteEmployee(context),
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('Delete Forever'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade900,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Color(0xFF666666),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value ?? 'N/A',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
