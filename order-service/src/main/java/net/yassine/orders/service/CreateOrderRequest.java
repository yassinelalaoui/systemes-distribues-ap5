package net.yassine.orders.service;

import java.util.List;

public record CreateOrderRequest(List<Item> items) {
    public record Item(String productId, int quantity) {}
}
