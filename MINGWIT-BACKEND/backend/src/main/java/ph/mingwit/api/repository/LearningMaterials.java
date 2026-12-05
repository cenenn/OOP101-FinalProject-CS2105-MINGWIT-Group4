package ph.mingwit.api.repository;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import ph.mingwit.api.model.LearningMaterial;

public interface LearningMaterials extends JpaRepository<LearningMaterial, String> {
  List<LearningMaterial> findByPublishedTrueOrderByUpdatedAtDesc();
  List<LearningMaterial> findAllByOrderByUpdatedAtDesc();
}
