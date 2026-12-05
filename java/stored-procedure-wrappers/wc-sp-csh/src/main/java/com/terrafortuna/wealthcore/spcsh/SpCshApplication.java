/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import com.terrafortuna.wealthcore.spclient.CashSpClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.core.JdbcTemplate;

/** REST wrapper over CSHSP001/002 (client portal balances, money-movement pre-check). */
@SpringBootApplication
public class SpCshApplication {
    public static void main(String[] args) {
        SpringApplication.run(SpCshApplication.class, args);
    }

    @Bean
    CashSpClient cashSpClient(JdbcTemplate jdbc, @Value("${wc.sp.csh-schema:wcl_csh}") String schema) {
        return new CashSpClient(jdbc, schema);
    }
}
