
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class VetFinder extends StatefulWidget {
  const VetFinder({super.key});

  @override
  State<VetFinder> createState() => _VetFinderState();
}

class _VetFinderState extends State<VetFinder> {
  final TextEditingController _locationController =
      TextEditingController();

  String _selectedService = 'General Vet';
  bool _isSearching = false;

  final Map<String, String> _services = {
    'General Vet': 'veterinary clinic',
    'Vaccinations': 'low cost pet vaccination clinic',
    'Emergency': 'emergency animal hospital',
    'Low-Cost Care': 'low cost veterinary clinic',
    'Spay / Neuter': 'low cost spay neuter clinic',
    'Dental Care': 'veterinary dental clinic',
  };

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _findVets() async {
    final location = _locationController.text.trim();

    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a city or ZIP code'),
        ),
      );
      return;
    }

    setState(() => _isSearching = true);

    try {
      final query =
          '${_services[_selectedService]} near $location';

      final uri = Uri.https(
        'www.google.com',
        '/maps/search/',
        {
          'api': '1',
          'query': query,
        },
      );

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        throw Exception('Unable to open Google Maps');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Search failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Find Veterinary Care',
            style: Theme.of(context)
                .textTheme
                .headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Discover veterinary clinics and affordable '
            'care options near you.',
          ),

          const SizedBox(height: 24),

          TextField(
            controller: _locationController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _findVets(),
            decoration: const InputDecoration(
              labelText: 'City or ZIP code',
              hintText: 'e.g. Chicago, IL',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Select a service',
            style: Theme.of(context)
                .textTheme
                .titleMedium,
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final service in _services.keys)
                ChoiceChip(
                  label: Text(service),
                  selected: _selectedService == service,
                  onSelected: (_) {
                    setState(() {
                      _selectedService = service;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed:
                _isSearching ? null : _findVets,
            icon: const Icon(Icons.search),
            label: Text(
              _isSearching
                  ? 'Searching...'
                  : 'Find Vets',
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'Tip: Contact the clinic to confirm '
            'appointment availability, service prices, '
            'and financial assistance options.',
          ),
        ],
      ),
    );
  }
}
