export interface Product {
  id: string;
  name: string;
  price: number;
  quantity: number;
}

export interface ProductItem {
  id: number;
  productId: string;
  productName: string;
  itemPrice: number;
  quantity: number;
  subTotal: number;
}

export interface CustomerOrder {
  id: string;
  date: string;
  status: string;
  productItems: ProductItem[];
  totalOrder: number;
}

export interface CreateOrderRequest {
  items: Array<{ productId: string; quantity: number }>;
}
