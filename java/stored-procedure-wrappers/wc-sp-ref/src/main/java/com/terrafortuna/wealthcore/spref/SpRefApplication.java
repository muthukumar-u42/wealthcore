/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spref;

import com.terrafortuna.wealthcore.spclient.RefSpClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.core.JdbcTemplate;

/** REST wrapper over REFSP011/015 (security lookup for order entry and onboarding, CUSIP validation). */
@SpringBootApplication
public class SpRefApplication {
    public static void main(String[] args) {
        SpringApplication.run(SpRefApplication.class, args);
    }

    @Bean
    RefSpClient refSpClient(JdbcTemplate jdbc, @Value("${wc.sp.ref-schema:wcl_ref}") String schema) {
        return new RefSpClient(jdbc, schema);
    }
}
