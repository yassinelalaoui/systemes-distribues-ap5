package net.yassine.inventory;

import java.util.List;
import net.yassine.security.JwtSecurityConfiguration;
import net.yassine.inventory.domain.Product;
import net.yassine.inventory.repository.ProductRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;

@SpringBootApplication
@Import(JwtSecurityConfiguration.class)
public class InventoryApplication {
    public static void main(String[] args) { SpringApplication.run(InventoryApplication.class, args); }

    @Bean
    CommandLineRunner seedProducts(ProductRepository products) {
        return args -> {
            if (products.count() == 0) {
                products.saveAll(List.of(
                    new Product("P01", "Ordinateur portable", 8999.00, 12),
                    new Product("P02", "Clavier mécanique", 749.00, 35),
                    new Product("P03", "Écran 27 pouces", 2699.00, 18)));
            }
        };
    }
}
