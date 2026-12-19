package net.yassine.orders.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;
import net.yassine.orders.client.InventoryClient;
import net.yassine.orders.client.InventoryProduct;
import net.yassine.orders.domain.CustomerOrder;
import net.yassine.orders.domain.ProductItem;
import net.yassine.orders.repository.OrderRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class OrderService {
    private final OrderRepository orders;
    private final InventoryClient inventory;

    public OrderService(OrderRepository orders, InventoryClient inventory) { this.orders=orders; this.inventory=inventory; }

    @Transactional(readOnly = true)
    public List<CustomerOrder> all() { return orders.findAll(); }

    @Transactional(readOnly = true)
    public CustomerOrder byId(String id) {
        return orders.findById(id).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Commande introuvable: " + id));
    }

    @Transactional
    public CustomerOrder create(CreateOrderRequest request) {
        if (request == null || request.items() == null || request.items().isEmpty()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Une commande doit contenir au moins un article.");
        }
        CustomerOrder order = new CustomerOrder(UUID.randomUUID().toString(), LocalDateTime.now(), "PENDING");
        for (CreateOrderRequest.Item item : request.items()) {
            if (item.quantity() < 1) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "La quantité doit être positive.");
            InventoryProduct product = inventory.findById(item.productId());
            order.addProductItem(new ProductItem(product.id(), product.name(), product.price(), item.quantity()));
        }
        return orders.save(order);
    }
}
