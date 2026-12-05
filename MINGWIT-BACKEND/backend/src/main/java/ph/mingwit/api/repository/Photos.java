package ph.mingwit.api.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import ph.mingwit.api.model.EvidencePhoto;

public interface Photos extends JpaRepository<EvidencePhoto, String> {}
