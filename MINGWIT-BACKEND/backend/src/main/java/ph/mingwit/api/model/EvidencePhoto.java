package ph.mingwit.api.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Column;
import jakarta.persistence.Lob;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.util.Base64;
import java.util.Locale;
import java.util.Set;
import javax.imageio.ImageIO;
import ph.mingwit.api.util.Coast;

@Entity
public class EvidencePhoto {
  @Id String id;

  @Lob
  @Column(columnDefinition = "MEDIUMBLOB")
  byte[] bytes;

  protected EvidencePhoto() {}

  public EvidencePhoto(String id, byte[] bytes) {
    this.id = id;
    this.bytes = bytes;
  }

  public static byte[] jpeg(String encoded) {
    try {
      byte[] input = Base64.getDecoder().decode(encoded);
      if (input.length > 2_000_000) throw Coast.bad("Photo exceeds 2 MB.");
      try (var stream = ImageIO.createImageInputStream(new ByteArrayInputStream(input))) {
        var readers = ImageIO.getImageReaders(stream);
        if (!readers.hasNext()) throw Coast.bad("Use a JPEG or PNG.");
        var reader = readers.next();
        try {
          if (!Set.of("jpeg", "png").contains(reader.getFormatName().toLowerCase(Locale.ROOT)))
            throw Coast.bad("Use a JPEG or PNG.");
          reader.setInput(stream, true, true);
          if ((long) reader.getWidth(0) * reader.getHeight(0) > 12000000)
            throw Coast.bad("Resize the photo.");
          var img = reader.read(0);
          var flat = new BufferedImage(img.getWidth(), img.getHeight(), BufferedImage.TYPE_INT_RGB);
          var g = flat.createGraphics();
          try {
            g.drawImage(img, 0, 0, null);
          } finally {
            g.dispose();
          }
          var output = new ByteArrayOutputStream();
          ImageIO.write(flat, "jpeg", output);
          return output.toByteArray();
        } finally {
          reader.dispose();
        }
      }
    } catch (IOException | IllegalArgumentException ex) {
      throw Coast.bad("Invalid image.");
    }
  }

  public byte[] getBytes() {
    return bytes;
  }
}
