package com.knrdreamhomes.erp;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class KnrErpApplication {
  public static void main(String[] args) {
    SpringApplication.run(KnrErpApplication.class, args);
  }
}