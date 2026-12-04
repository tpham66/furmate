import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/pet.dart';
import '../../services/vet_finder_service.dart'; // Adjust path if needed.

class VetFinder extends StatefulWidget {
  const VetFinder({super.key, required this.pet});
  final Pet pet;

  @override
  State<VetFinder> createState() => _VetFinderState();
}

class _VetFinderState extends State<VetFinder> {
  final TextEditingController _locationController =
      TextEditingController();

  final VetService _vetService = VetService();

  final Set<String> selectedServices = <String>{};
  Set<String> _appliedFilters = <String>{};

  bool _isSearching = false;
  bool _hasSearched = false;
  String? _error;

  List<Veterinarian> _vets = [];

  final List<String> _services = [
    'Vaccinations',
    'Emergency',
    'Low-Cost Care',
    'Spay / Neuter',
    'Dental Care',
  ];

  int _radiusMiles = 10;
  int _appliedRadiusMiles = 10;
  final List<int> _radiusOptions = [10, 20, 50, 100];

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _findVets() async {
    final location = _locationController.text.trim();

    if (location.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a city or ZIP code'),
        ),
      );
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = true;
      _error = null;
      _vets = [];
    });

    try {
      final servicesSnapshot = Set<String>.from(selectedServices);
      final results = await _vetService.searchVets(location, services: servicesSnapshot, radiusMiles: _radiusMiles);

      if (!mounted) return;

      setState(() {
        _vets = results;
        _appliedFilters = servicesSnapshot;
        _appliedRadiusMiles = _radiusMiles;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        throw Exception('Unable to open link');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open link: $e')),
      );
    }
  }

  Widget _buildVetCard(Veterinarian vet) {
    final requested = _appliedFilters.toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_hospital_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    vet.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(vet.address)),
              ],
            ),

            if (vet.phone != null && vet.phone!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(vet.phone!)),
                ],
              ),
            ],

            if (requested.isNotEmpty) ...[
              const SizedBox(height: 12),

              for (final service in requested)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        vet.services.contains(service)
                            ? Icons.check_circle_outline
                            : Icons.help_outline,
                        size: 18,
                        color: vet.services.contains(service)
                            ? Colors.green
                            : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          vet.services.contains(service)
                              ? '$service — Website-listed'
                              : '$service — Not confirmed',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: vet.mapsUrl.isEmpty
                      ? null
                      : () => _openUrl(vet.mapsUrl),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('View Map'),
                ),

                if (vet.website != null &&
                    vet.website!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(vet.website!),
                    icon: const Icon(Icons.language),
                    label: const Text('Website'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Find Veterinary Care',
            style: Theme.of(context).textTheme.headlineSmall,
          ),

          const SizedBox(height: 5),

          const Text(
            'Discover veterinary clinics and affordable '
            'care options near you.',
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Search radius: $_radiusMiles miles',
                style: Theme.of(context).textTheme.bodyMedium,
              ),

              MenuAnchor(
                builder: (context, controller, child) {
                  return IconButton(
                    tooltip: 'Filter by distance',
                    icon: const Icon(Icons.filter_list),
                    onPressed: () {
                      if (controller.isOpen) {
                        controller.close();
                      } else {
                        controller.open();
                      }
                    },
                  );
                },

                menuChildren: [
                  for (final miles in [10, 20, 50, 100])
                    MenuItemButton(
                      onPressed: () {
                        setState(() {
                          _radiusMiles = miles;
                        });
                      },

                      trailingIcon: _radiusMiles == miles
                          ? const Icon(
                              Icons.check,
                              size: 18,
                            )
                          : null,

                      child: Text('$miles miles'),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _locationController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              if (!_isSearching) _findVets();
            },
            decoration: const InputDecoration(
              labelText: 'City or ZIP code',
              hintText: 'e.g. Chicago, IL',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 24),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final service in _services)
                FilterChip(
                  label: Text(service),
                  selected: selectedServices.contains(service),
                  showCheckmark: true,
                  onSelected: (isSelected) {
                    setState(() {
                      if (isSelected) {
                        selectedServices.add(service);
                      } else {
                        selectedServices.remove(service);
                      }
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 8),

          const Text(
            'Click Find Vets after changing filters.',
            style: TextStyle(fontSize: 12),
          ),

          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed: _isSearching ? null : _findVets,
            icon: const Icon(Icons.search),
            label: Text(
              _isSearching ? 'Searching...' : 'Find Vets',
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            '✨Tip: Contact the clinic to confirm '
            'appointment availability, service prices, '
            'and financial assistance options.',
            style: TextStyle(fontSize: 12),
          ),

          const SizedBox(height: 48),

          if (_isSearching)
            const Center(
              child: CircularProgressIndicator(),
            ),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),

          if (!_isSearching &&
              _error == null &&
              _hasSearched &&
              _vets.isEmpty)
            const Text(
              'No veterinary clinics found in this area.',
            ),

          if (_vets.isNotEmpty) ...[
            Text(
              '${_vets.length} Veterinary Clinics Found',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            if (selectedServices.isNotEmpty)
            const SizedBox(height: 5),
            const Text(
              'Clinics with documented services appear first. '
              'Other clinics may offer these services but have not '
              'been confirmed yet.',
              style: TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 24),

            for (final vet in _vets)
              _buildVetCard(vet),

            const Text(
              'Location data: Geoapify / '
              'OpenStreetMap contributors',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
