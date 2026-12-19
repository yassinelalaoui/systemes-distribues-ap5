import { Component, OnInit } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { CreateOrderRequest, CustomerOrder, Product } from '../models';

@Component({ selector: 'app-orders', templateUrl: './orders.component.html', standalone: false })
export class OrdersComponent implements OnInit {
  products: Product[] = [];
  orders: CustomerOrder[] = [];
  selectedOrder?: CustomerOrder;
  productId = '';
  quantity = 1;
  error = '';
  success = '';
  busy = false;
  constructor(private readonly http: HttpClient) {}

  ngOnInit(): void {
    this.http.get<Product[]>('http://localhost:8087/api/products').subscribe({
      next: items => { this.products = items; if (items.length) this.productId = items[0].id; },
      error: () => this.error = 'Le catalogue Inventory Service est indisponible.',
    });
    this.reloadOrders();
  }

  reloadOrders(): void {
    this.http.get<CustomerOrder[]>('http://localhost:8088/api/orders').subscribe({
      next: orders => this.orders = orders,
      error: err => this.error = `Impossible de charger les commandes (${err.status || 'réseau'}).`,
    });
  }

  createOrder(): void {
    this.error = ''; this.success = ''; this.busy = true;
    const request: CreateOrderRequest = { items: [{ productId: this.productId, quantity: this.quantity }] };
    this.http.post<CustomerOrder>('http://localhost:8088/api/orders', request).subscribe({
      next: order => { this.selectedOrder = order; this.success = 'Commande créée et enregistrée.'; this.busy = false; this.reloadOrders(); },
      error: err => { this.error = `La création a échoué (${err.status || 'réseau'}).`; this.busy = false; },
    });
  }

  showOrder(order: CustomerOrder): void {
    this.http.get<CustomerOrder>(`http://localhost:8088/api/orders/${order.id}`).subscribe({
      next: details => this.selectedOrder = details,
      error: err => this.error = `Détail indisponible (${err.status || 'réseau'}).`,
    });
  }
}
