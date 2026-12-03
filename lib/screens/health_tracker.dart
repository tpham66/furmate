import 'package:material_ui/material_ui.dart';
import '../data/pet.dart';
import '../widgets/health/vet_finder.dart';

class HealthTracker extends StatefulWidget {
  final Pet pet;

  const HealthTracker({super.key, required this.pet});

  @override
  State<HealthTracker> createState() => HealthTrackerState();
}

class HealthTrackerState extends State<HealthTracker> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: VetFinder(),),
        Divider(),
  
      ],
    );
  }
}