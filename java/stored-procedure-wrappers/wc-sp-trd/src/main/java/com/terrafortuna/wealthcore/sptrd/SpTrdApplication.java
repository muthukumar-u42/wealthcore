/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import com.terrafortuna.wealthcore.spclient.TradeSpClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.core.JdbcTemplate;

/** REST wrapper over the TRD stored procedures (trade inquiry, blotter, confirm reprint, cancel maker-checker). */
@SpringBootApplication
public class SpTrdApplication {
    public static void main(String[] args) {
        SpringApplication.run(SpTrdApplication.class, args);
    }

    @Bean
    TradeSpClient tradeSpClient(JdbcTemplate jdbc, @Value("${wc.sp.trd-schema:wcl_trd}") String schema) {
        return new TradeSpClient(jdbc, schema);
    }
}
