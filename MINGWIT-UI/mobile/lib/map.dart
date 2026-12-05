import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'store.dart';
import 'ui.dart';

class CoastMap extends StatelessWidget {
  final CoastStore d;
  final LatLng? focus, selected;
  final List<Json> reports;
  final ValueChanged<LatLng>? pick;
  final ValueChanged<Json>? detail;
  const CoastMap(
    this.d, {
    this.focus,
    this.selected,
    this.reports = const [],
    this.pick,
    this.detail,
    super.key,
  });
  @override
  Widget build(BuildContext c) => SizedBox(
    height: pick == null ? 285 : 220,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: selected ?? focus ?? const LatLng(13.81, 120.97),
          initialZoom: selected != null
              ? 12.0
              : focus != null
              ? 11.0
              : 9.0,
          minZoom: 8,
          maxZoom: 18,
          onTap: (_, v) => pick?.call(v),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'ph.mingwit.coastwatch',
          ),
          MarkerLayer(
            markers: [
              for (final r in reports)
                Marker(
                  point: LatLng(r['lat'], r['lon']),
                  width: 48,
                  height: 48,
                  child: IconButton(
                    tooltip: d.category(r['hazard']),
                    onPressed: () => detail?.call(r),
                    icon: Icon(
                      Icons.location_on,
                      color: r['status'] == 'OFFICIAL_SOURCE'
                          ? palm
                          : const Color(0xffa25325),
                      size: 34,
                    ),
                  ),
                ),
              if (selected != null)
                Marker(
                  point: selected!,
                  child: const Icon(Icons.location_on, color: palm),
                ),
            ],
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Material(
              color: Colors.white,
              child: InkWell(
                onTap: () => link(c, 'https://www.openstreetmap.org/copyright'),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 11, color: ink),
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
