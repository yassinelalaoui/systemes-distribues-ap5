package net.yassine.orders.domain;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.ManyToOne;

@Entity
public class ProductItem {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) private Long id;
    private String productId;
    private String productName;
    private double itemPrice;
    private int quantity;
    @ManyToOne(fetch = FetchType.LAZY)
    @JsonIgnore
    private CustomerOrder order;

    protected ProductItem() {}
    public ProductItem(String productId, String productName, double itemPrice, int quantity) {
        this.productId=productId; this.productName=productName; this.itemPrice=itemPrice; this.quantity=quantity;
    }
    public Long getId() { return id; }
    public String getProductId() { return productId; }
    public String getProductName() { return productName; }
    public double getItemPrice() { return itemPrice; }
    public int getQuantity() { return quantity; }
    public double getSubTotal() { return itemPrice * quantity; }
    void setOrder(CustomerOrder order) { this.order=order; }
}
