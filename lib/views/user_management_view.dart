import 'package:flutter/material.dart';

class UserManagementView extends StatefulWidget {
  final Map users;
  const UserManagementView({super.key, required this.users});

  @override
  State<UserManagementView> createState() => _UserManagementViewState();
}

class _UserManagementViewState extends State<UserManagementView> {
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    List userList = widget.users.entries.map((e) => e.value).toList();
    if (_searchQuery.isNotEmpty) {
      userList = userList
          .where((u) => "${u['firstName'] ?? ''} ${u['lastName'] ?? ''}"
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          _buildDataTable(userList),
        ],
      ),
    );
  }

  Widget _buildDataTable(List data) {
    return SizedBox(
        width: double.infinity,
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.red[50]),
          columns: const [
            DataColumn(label: Text('ชื่อ-นามสกุล')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('สถานะสิทธิ์'))
          ],
          rows: data
              .map((u) => DataRow(cells: [
                    DataCell(Text(
                        "${u['firstName'] ?? '-'} ${u['lastName'] ?? ''}")),
                    DataCell(Text(u['gmail'] ?? '-')),
                    DataCell(Text(u['role'] ?? 'User')),
                  ]))
              .toList(),
        ));
  }
}
