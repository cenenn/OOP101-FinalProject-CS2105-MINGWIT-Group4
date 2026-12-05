package ph.mingwit.api.util;

import java.net.URI;
import java.util.Map;
import java.util.Set;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

public final class Coast {
  private Coast() {}

  public record Point(double lat, double lon) {}

  public static final Map<String, Point> towns =
      Map.ofEntries(
          Map.entry("Mabini", new Point(13.7576, 120.927)),
          Map.entry("Tingloy", new Point(13.66, 120.87)),
          Map.entry("Bauan", new Point(13.789, 121.002)),
          Map.entry("Batangas City", new Point(13.751, 121.041)),
          Map.entry("San Juan", new Point(13.677, 121.398)),
          Map.entry("Lobo", new Point(13.644, 121.217)),
          Map.entry("Lian", new Point(13.953, 120.627)),
          Map.entry("Nasugbu", new Point(14.073, 120.628)),
          Map.entry("Calatagan", new Point(13.833, 120.626)),
          Map.entry("Balayan", new Point(13.939, 120.728)),
          Map.entry("Calaca", new Point(13.925, 120.814)),
          Map.entry("Lemery", new Point(13.88, 120.909)),
          Map.entry("Taal", new Point(13.867, 120.915)),
          Map.entry("San Luis", new Point(13.82, 120.932)),
          Map.entry("San Pascual", new Point(13.794, 121.026)));

  public static Set<String> townNames() {
    return towns.keySet();
  }

  public static void check(String town, double lat, double lon) {
    var p = towns.get(town);
    if (p == null
        || !Double.isFinite(lat)
        || !Double.isFinite(lon)
        || Math.abs(lat) > 90
        || Math.abs(lon) > 180
        || km(p.lat, p.lon, lat, lon) > 25)
      throw bad("Select a point within 25 km of the chosen coastal town.");
  }

  public static double km(double a, double b, double c, double d) {
    double h =
        Math.pow(Math.sin(Math.toRadians(c - a) / 2), 2)
            + Math.cos(Math.toRadians(a))
                * Math.cos(Math.toRadians(c))
                * Math.pow(Math.sin(Math.toRadians(d - b) / 2), 2);
    return 12742 * Math.asin(Math.sqrt(Math.min(1, h)));
  }

  public static boolean official(String s) {
    if (s == null) return false;
    try {
      var u = URI.create(s);
      return "https".equals(u.getScheme())
          && u.getUserInfo() == null
          && u.getHost() != null
          && (u.getHost().endsWith(".gov.ph")
              || Set.of(
                      "habhub.philhabs.net",
                      "www.bfar-frmdhabmonitoring.com.ph",
                      "bfar-frmdhabmonitoring.com.ph")
                  .contains(u.getHost()));
    } catch (IllegalArgumentException e) {
      return false;
    }
  }

  public static ResponseStatusException bad(String s) {
    return new ResponseStatusException(HttpStatus.BAD_REQUEST, s);
  }
}
