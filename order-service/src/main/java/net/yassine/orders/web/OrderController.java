package net.yassine.orders.web;

import java.util.List;
import net.yassine.orders.domain.CustomerOrder;
import net.yassine.orders.service.CreateOrderRequest;
import net.yassine.orders.service.OrderService;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/orders")
public class OrderController {
    private final OrderService orders;
    public OrderController(OrderService orders) { this.orders=orders; }

    @GetMapping
    @PreAuthorize("hasAnyRole('USER','ADMIN')")
    public List<CustomerOrder> all() { return orders.all(); }

    @GetMapping("/{id}")
    @PreAuthorize("hasAnyRole('USER','ADMIN')")
    public CustomerOrder byId(@PathVariable("id") String id) { return orders.byId(id); }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasAnyRole('USER','ADMIN')")
    public CustomerOrder create(@RequestBody CreateOrderRequest request) { return orders.create(request); }
}
