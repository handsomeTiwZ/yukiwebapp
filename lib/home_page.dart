import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // --- 1. Hero Section (ส่วนบน) ---
            _buildHeroSection(),

            // --- 2. Services Section (ส่วนบริการของเรา) ---
            _buildServicesSection(context),

            const SizedBox(height: 100), // ระยะห่างด้านล่างสุด
          ],
        ),
      ),
    );
  }

  // ส่วน Hero Section ที่ปรับปรุงแล้ว (สะอาดตา)
  Widget _buildHeroSection() {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/banner1.jpg'),
          fit: BoxFit.cover,
          opacity: 0.8, // ปรับความโปร่งใสของภาพพื้นหลัง
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 60.0, vertical: 80.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YUKI ENGINEERING',
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 102, 255, 0),
                      height: 1.2,
                    ),
                  ),
                  const Text(
                    'ยูกิ เอ็นจิเนียริ่ง',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 102, 255, 0),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'บริการงานติดตั้งเครื่องทำความเย็น งานบำรุงรักษา โอเวอร์ฮอล คอมเพรสเซอร์ เรามีทีมช่างทีมีคุณภาพ มีประสบการณ์ มีความรู้ ความเชียวชาญในการทํางานมาหลายปี พร้อมอํานวยความสะดวก ด้วยความรวดเร็ว ทั้งการบริการและให้คําแนะนำแก่ลูกค้า',
                    style: TextStyle(
                      fontSize: 24,
                      color: Color.fromARGB(255, 255, 255, 255),
                      fontWeight: FontWeight.bold,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 40),
            Expanded(
              flex: 1,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.blueGrey.withOpacity(0.05),
                      width: 20,
                    ),
                  ),
                  child: const CircleAvatar(
                    radius: 240,
                    backgroundImage: AssetImage(
                      'assets/images/photo_1.jpg',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServicesSection(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Container(
      // ปรับ Padding ตามขนาดหน้าจอ: จอเล็ก Padding น้อย, จอใหญ่ Padding มาก
      padding: EdgeInsets.symmetric(
        horizontal: screenWidth > 1200
            ? 100.0
            : screenWidth > 600
                ? 40.0
                : 20.0,
        vertical: 40,
      ),
      child: Column(
        children: [
          Text(
            'บริการของเรา',
            style: TextStyle(
              // ปรับขนาดฟอนต์ตามหน้าจอ
              fontSize: screenWidth > 600 ? 32 : 24,
              fontWeight: FontWeight.bold,
              color: const Color.fromARGB(255, 0, 223, 37),
            ),
          ),
          SizedBox(height: screenWidth > 600 ? 60 : 30),

          // ใช้ LayoutBuilder เพื่อให้ Grid ปรับตัวตามพื้นที่ที่เหลือ
          LayoutBuilder(
            builder: (context, constraints) {
              // คำนวณจำนวนคอลัมน์
              int crossAxisCount = constraints.maxWidth > 1100 ? 2 : 1;

              // คำนวณสัดส่วน Card: จอกว้างให้สัดส่วนยาวกว่าจอแคบ
              double aspectRatio = constraints.maxWidth > 1400
                  ? 3.5
                  : constraints.maxWidth > 600
                      ? 2.8
                      : 1.8;

              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 25,
                crossAxisSpacing: 25,
                childAspectRatio: aspectRatio,
                children: [
                  _buildServiceCard(context, Icons.settings_suggest,
                      'installation work', 'งานติดตั้ง'),
                  _buildServiceCard(context, Icons.build_circle,
                      'maintenance work', 'งานบำรุงรักษา'),
                  _buildServiceCard(context, Icons.ac_unit,
                      'Compressor overhaul', 'โอเวอร์ฮอล คอมเพรสเซอร์'),
                  _buildServiceCard(context, Icons.electric_bolt,
                      'Electrical work', 'งานไฟฟ้าและระบบควบคุม'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(
      BuildContext context, IconData icon, String title, String description) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Card(
      elevation: 2,
      shadowColor: const Color.fromARGB(31, 0, 0, 0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        // ปรับระยะห่างภายในตามขนาดจอ
        padding: EdgeInsets.all(screenWidth > 600 ? 30.0 : 20.0),
        child: Row(
          children: [
            // ขนาดไอคอนที่ยืดหยุ่น
            Container(
              padding: EdgeInsets.all(screenWidth > 600 ? 15 : 10),
              decoration: BoxDecoration(
                color: Colors.blueGrey[50],
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  size: screenWidth > 600 ? 40 : 28,
                  color: const Color.fromARGB(255, 0, 180, 9)),
            ),
            SizedBox(width: screenWidth > 600 ? 25 : 15),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      // ปรับฟอนต์ชื่อบริการ
                      fontSize: screenWidth > 600 ? 20 : 16,
                      fontWeight: FontWeight.bold,
                      color: const Color.fromARGB(255, 43, 255, 0),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(
                        // ปรับฟอนต์คำอธิบาย
                        fontSize: screenWidth > 600 ? 15 : 13,
                        color: const Color.fromARGB(255, 66, 209, 0)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
