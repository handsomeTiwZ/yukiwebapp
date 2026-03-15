import 'package:flutter/material.dart';

class JobAllView extends StatefulWidget {
  final Map jobs;
  const JobAllView({super.key, required this.jobs});

  @override
  State<JobAllView> createState() => _JobAllViewState();
}

class _JobAllViewState extends State<JobAllView> {
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    List allJobList = widget.jobs.entries.map((e) {
      var val = e.value;
      val['id'] = e.key;
      return val;
    }).toList();

    if (_searchQuery.isNotEmpty) {
      allJobList = allJobList
          .where((j) =>
              (j['jobType'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()) ||
              (j['status'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()))
          .toList();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(color: Colors.white),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(allJobList),
          const SizedBox(height: 20),
          _buildDataTable(allJobList),
        ],
      ),
    );
  }

  Widget _buildTopBar(List data) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 300,
          child: TextField(
            decoration: const InputDecoration(
                hintText: 'ค้นหาประเภทงาน/สถานะ...',
                prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTable(List jobs) {
    return SizedBox(
      width: double.infinity,
      child: DataTable(
        headingRowColor: MaterialStateProperty.all(Colors.orange[50]),
        columns: const [
          DataColumn(label: Text('รหัสงาน')),
          DataColumn(label: Text('ประเภทงาน')),
          DataColumn(label: Text('สถานที่')),
          DataColumn(label: Text('สถานะงาน')),
        ],
        rows: jobs
            .map((j) => DataRow(cells: [
                  DataCell(Text(j['id'].toString().substring(0, 5))),
                  DataCell(Text(j['jobType'] ?? '-')),
                  DataCell(Text(j['location'] ?? '-')),
                  DataCell(Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _getStatusColor(j['status']),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(j['status'] ?? 'N/A',
                        style:
                            const TextStyle(color: Colors.white, fontSize: 12)),
                  )),
                ]))
            .toList(),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'เสร็จสิ้น':
        return Colors.green;
      case 'กำลังดำเนินการ':
        return Colors.blue;
      case 'รอดำเนินการ':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
