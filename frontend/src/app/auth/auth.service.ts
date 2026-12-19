import { Injectable } from '@angular/core';
import Keycloak, { KeycloakInstance } from 'keycloak-js';

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly keycloak: KeycloakInstance = new Keycloak({
    url: 'http://localhost:8080',
    realm: 'glsid',
    clientId: 'ecom-angular-client',
  });

  init(): Promise<boolean> {
    return this.keycloak.init({ onLoad: 'check-sso', checkLoginIframe: false, pkceMethod: 'S256' });
  }

  isAuthenticated(): boolean { return Boolean(this.keycloak.authenticated); }
  username(): string { return this.keycloak.tokenParsed?.['preferred_username'] ?? ''; }
  hasRole(role: string): boolean { return this.keycloak.hasRealmRole(role); }

  login(redirectUri = window.location.href): Promise<void> {
    return this.keycloak.login({ redirectUri });
  }

  logout(): Promise<void> { return this.keycloak.logout({ redirectUri: window.location.origin }); }

  async freshToken(): Promise<string | undefined> {
    if (!this.isAuthenticated()) return undefined;
    await this.keycloak.updateToken(30);
    return this.keycloak.token;
  }
}
