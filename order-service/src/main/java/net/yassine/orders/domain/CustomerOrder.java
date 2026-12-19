package net.yassine.orders.domain;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;

@Entity
@Table(name = "orders")
public class CustomerOrder {
    @Id private String id;
    private LocalDateTime date;
    private String status;
    @OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<ProductItem> productItems = new ArrayList<>();

    protected CustomerOrder() {}
    public CustomerOrder(String id, LocalDateTime date, String status) { this.id=id; this.date=date; this.status=status; }
    public void addProductItem(ProductItem item) { productItems.add(item); item.setOrder(this); }
    public String getId() { return id; }
    public LocalDateTime getDate() { return date; }
    public String getStatus() { return status; }
    public List<ProductItem> getProductItems() { return productItems; }
    public double getTotalOrder() { return productItems.stream().mapToDouble(ProductItem::getSubTotal).sum(); }
}
