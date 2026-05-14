// import 'package:flutter/material.dart';
//
// class EliminatedScreen extends StatelessWidget {
//   const EliminatedScreen({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFF040914),
//       body: SafeArea(
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.symmetric(horizontal: 24),
//           child: Column(
//             children: [
//               const SizedBox(height: 40),
//
//               // --- ELIMINATED HEADER ---
//               const Icon(Icons.💀, size: 60, color: Color(0xFFFF5F5F)), // Or use a custom SVG/Image
//               const SizedBox(height: 16),
//               const Text(
//                 "ELIMINATED",
//                 style: TextStyle(
//                   fontSize: 48,
//                   fontWeight: FontWeight.w900,
//                   color: Color(0xFFFF5F5F),
//                   letterSpacing: 2,
//                   shadows: [
//                     Shadow(blurRadius: 15, color: Color(0xFFFF5F5F).withOpacity(0.5)),
//                   ],
//                 ),
//               ),
//               const Text(
//                 "You've been eliminated! Better luck\nnext time.",
//                 textAlign: TextAlign.center,
//                 style: TextStyle(color: Colors.white54, fontSize: 14, height: 1.5),
//               ),
//               const SizedBox(height: 40),
//
//               // --- PLAYER PROFILE CARD ---
//               _buildProfileCard(),
//               const SizedBox(height: 24),
//
//               // --- STATS SECTION ---
//               _buildStatRow("TOTAL QUESTIONS", "42", Icons.help_outline),
//               const SizedBox(height: 12),
//               _buildStatRow("CORRECT ANSWERS", "37", Icons.check_circle_outline, isGreen: true),
//               const SizedBox(height: 32),
//
//               // --- SURVIVORS SECTION ---
//               _buildSurvivorsList(),
//               const SizedBox(height: 40),
//
//               // --- PLAY AGAIN BUTTON ---
//               _buildPlayAgainButton(context),
//               const SizedBox(height: 20),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildProfileCard() {
//     return Container(
//       padding: const EdgeInsets.all(24),
//       decoration: BoxDecoration(
//         color: const Color(0xFF0D1221),
//         borderRadius: BorderRadius.circular(30),
//         border: Border.all(color: Colors.white10),
//       ),
//       child: Column(
//         children: [
//           const CircleAvatar(
//             radius: 40,
//             backgroundColor: Colors.purpleAccent,
//             child: Icon(Icons.person, size: 40, color: Colors.white),
//           ),
//           const SizedBox(height: 16),
//           const Text("PLAYER PROFILE", style: TextStyle(color: Colors.cyanAccent, fontSize: 10, letterSpacing: 1.5)),
//           const Text("CyberSeeker", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
//           const SizedBox(height: 16),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               _buildSmallBadge("RANK", "#12", Colors.purpleAccent),
//               const SizedBox(width: 12),
//               _buildSmallBadge("SCORE", "8,450", Colors.cyanAccent),
//             ],
//           )
//         ],
//       ),
//     );
//   }
//
//   Widget _buildSmallBadge(String label, String value, Color color) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
//       child: RichText(
//         text: TextSpan(
//           children: [
//             TextSpan(text: "$label  ", style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
//             TextSpan(text: value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildStatRow(String label, String value, IconData icon, {bool isGreen = false}) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(color: const Color(0xFF0D1221), borderRadius: BorderRadius.circular(15)),
//       child: Row(
//         children: [
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
//               const SizedBox(height: 4),
//               Text(value, style: TextStyle(color: isGreen ? const Color(0xFFBAFF39) : Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
//             ],
//           ),
//           const Spacer(),
//           Icon(icon, color: isGreen ? const Color(0xFFBAFF39) : Colors.white38),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildSurvivorsList() {
//     return Column(
//       children: [
//         Row(
//           children: [
//             const Icon(Icons.group_outlined, color: Colors.purpleAccent, size: 20),
//             const SizedBox(width: 8),
//             const Text("Survivors", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
//             const Spacer(),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//               decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
//               child: const Text("3 LEFT", style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
//             ),
//           ],
//         ),
//         const SizedBox(height: 16),
//         _buildSurvivorItem("NeonReaper", "Solving Riddle...", "14,200"),
//         const SizedBox(height: 12),
//         _buildSurvivorItem("VoidWalker", "Solving Riddle...", "12,850"),
//       ],
//     );
//   }
//
//   Widget _buildSurvivorItem(String name, String status, String score) {
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(color: const Color(0xFF12182B), borderRadius: BorderRadius.circular(15)),
//       child: Row(
//         children: [
//           const CircleAvatar(radius: 18, backgroundColor: Colors.white10),
//           const SizedBox(width: 12),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
//               Text(status, style: const TextStyle(color: Colors.white38, fontSize: 10)),
//             ],
//           ),
//           const Spacer(),
//           Text(score, style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildPlayAgainButton(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       height: 60,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(15),
//         gradient: const LinearGradient(colors: [Color(0xFF9BFFFF), Color(0xFF00E5FF)]),
//       ),
//       child: ElevatedButton(
//         style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
//         onPressed: () => Navigator.pushReplacementNamed(context, '/menu'),
//         child: const Text("PLAY AGAIN", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
//       ),
//     );
//   }
// }