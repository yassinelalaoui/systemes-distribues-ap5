import { Injectable } from '@angular/core';
import { HttpEvent, HttpHandler, HttpInterceptor, HttpRequest } from '@angular/common/http';
import { Observable, from, of, switchMap } from 'rxjs';
import { AuthService } from './auth.service';

@Injectable()
export class AuthInterceptor implements HttpInterceptor {
  constructor(private readonly auth: AuthService) {}

  intercept(request: HttpRequest<unknown>, next: HttpHandler): Observable<HttpEvent<unknown>> {
    if (!request.url.startsWith('http://localhost:8087/') && !request.url.startsWith('http://localhost:8088/')) return next.handle(request);
    const token = this.auth.isAuthenticated() ? from(this.auth.freshToken()) : of(undefined);
    return token.pipe(switchMap(value => {
      const authorized = value ? request.clone({ setHeaders: { Authorization: `Bearer ${value}` } }) : request;
      return next.handle(authorized);
    }));
  }
}
