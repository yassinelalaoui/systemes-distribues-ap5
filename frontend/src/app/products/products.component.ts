import { Component, OnInit } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Product } from '../models';

@Component({ selector: 'app-products', templateUrl: './products.component.html', standalone: false })
export class ProductsComponent implements OnInit {
  products: Product[] = [];
  error = '';
  loading = true;
  constructor(private readonly http: HttpClient) {}

  ngOnInit(): void {
    this.http.get<Product[]>('http://localhost:8087/api/products').subscribe({
      next: products => { this.products = products; this.loading = false; },
      error: err => { this.error = `Impossible de charger les produits (${err.status || 'réseau'}).`; this.loading = false; },
    });
  }
}
