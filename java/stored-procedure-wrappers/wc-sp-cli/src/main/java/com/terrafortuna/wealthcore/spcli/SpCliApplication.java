/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

import com.terrafortuna.wealthcore.spclient.ClientSpClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.core.JdbcTemplate;

/** REST wrapper over CLISP002/006 (account opening for Client Onboarding, account inquiry for ORD/servicing). */
@SpringBootApplication
public class SpCliApplication {
    public static void main(String[] args) {
        SpringApplication.run(SpCliApplication.class, args);
    }

    @Bean
    ClientSpClient clientSpClient(JdbcTemplate jdbc, @Value("${wc.sp.cli-schema:wcl_cli}") String schema) {
        return new ClientSpClient(jdbc, schema);
    }
}
