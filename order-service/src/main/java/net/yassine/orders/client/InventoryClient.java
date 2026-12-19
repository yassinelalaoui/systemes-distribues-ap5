package net.yassine.orders.client;

import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

@FeignClient(name = "inventory-service", url = "${inventory-service.url}", configuration = FeignTokenRelayConfiguration.class)
public interface InventoryClient {
    @GetMapping("/api/products/{id}")
    InventoryProduct findById(@PathVariable("id") String id);
}
