/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.core.JdbcTemplate;

/** REST wrapper over the ADV stored procedures (ADVSP001 create advisor). */
@SpringBootApplication
public class SpAdvApplication {
    public static void main(String[] args) {
        SpringApplication.run(SpAdvApplication.class, args);
    }

    @Bean
    AdvisorSpClient advisorSpClient(JdbcTemplate jdbc, @Value("${wc.sp.adv-schema:wcl_adv}") String schema) {
        return new AdvisorSpClient(jdbc, schema);
    }
}
