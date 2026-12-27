package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.TaskAttachment;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface TaskAttachmentRepository extends JpaRepository<TaskAttachment, Integer> {
  List<TaskAttachment> findByTaskIdOrderByUploadedAtDesc(Integer taskId);
  Optional<TaskAttachment> findByIdAndTaskId(Integer id, Integer taskId);
}
