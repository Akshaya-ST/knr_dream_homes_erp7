package com.knrdreamhomes.erp.repository;

import com.knrdreamhomes.erp.model.GoodsReceiptNote;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface GoodsReceiptNoteRepository extends JpaRepository<GoodsReceiptNote, String> {
  List<GoodsReceiptNote> findByProjectIdOrderByReceivedDateDesc(String projectId);
}
