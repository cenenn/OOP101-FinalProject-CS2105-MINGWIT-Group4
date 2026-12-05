package ph.mingwit.api.service;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.Notification;
import com.google.firebase.messaging.AndroidConfig;
import com.google.firebase.messaging.AndroidNotification;
import java.time.Instant;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import ph.mingwit.api.repository.Bulletins;

@Component
public class PushDispatcher {
  final Bulletins store;
  final boolean enabled;

  PushDispatcher(Bulletins store, @Value("${MINGWIT_PUSH:false}") boolean enabled) {
    this.store = store;
    this.enabled = enabled;
  }

  @Scheduled(fixedDelay = 60000)
  void deliver() {
    if (!enabled) return;
    try {
      if (FirebaseApp.getApps().isEmpty())
        FirebaseApp.initializeApp(
            FirebaseOptions.builder()
                .setCredentials(GoogleCredentials.getApplicationDefault())
                .build());
      for (var b : store.findTop10ByDeliveryAndWithdrawnAtIsNullOrderByPublishedAtAsc("PENDING")) {
        if (b.getPublishedAt().isBefore(Instant.now().minusSeconds(86400))) {
          store.delivery(b.getId(), "EXPIRED");
          continue;
        }
        var message =
            Message.builder()
                .setTopic("batangas-advisories")
                .putData("advisoryId", b.getId().toString())
                .setNotification(
                    Notification.builder().setTitle("MINGWIT · " + b.getArea()).setBody(b.getTitle()).build())
                .setAndroidConfig(
                    AndroidConfig.builder()
                        .setTtl(3600000)
                        .setNotification(
                            AndroidNotification.builder().setTag("bulletin-" + b.getId()).build())
                        .build())
                .build();
        FirebaseMessaging.getInstance().send(message);
        store.delivery(b.getId(), "SENT");
      }
    } catch (Exception e) {
      org.slf4j.LoggerFactory.getLogger(getClass())
          .warn("Push delivery pending ({})", e.getClass().getSimpleName());
    }
  }
}
