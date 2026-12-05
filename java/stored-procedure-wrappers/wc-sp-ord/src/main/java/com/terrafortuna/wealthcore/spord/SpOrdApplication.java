/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import com.terrafortuna.wealthcore.spclient.OrderSpClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.core.JdbcTemplate;

/** REST wrapper over ORDSP001 (Advisor Workstation order ticket -> mainframe order book). */
@SpringBootApplication
public class SpOrdApplication {
    public static void main(String[] args) {
        SpringApplication.run(SpOrdApplication.class, args);
    }

    @Bean
    OrderSpClient orderSpClient(JdbcTemplate jdbc, @Value("${wc.sp.ord-schema:wcl_ord}") String schema) {
        return new OrderSpClient(jdbc, schema);
    }
}
