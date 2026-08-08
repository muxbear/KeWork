import { Result } from '../../common/types/Models'
import { HttpClient } from '../http/HttpClient'
import { AuthService, LoginResult } from '../contracts/AuthService'

export class RealAuthService implements AuthService {
  async login(phone: string, code: string): Promise<Result<LoginResult>> {
    const r = await HttpClient.getInstance().post<LoginResult>('/api/v1/auth/login', { phone, code })
    if (r.ok) {
      HttpClient.getInstance().setToken(r.value.token)
    }
    return r
  }

  async oneClickLogin(providerToken: string): Promise<Result<LoginResult>> {
    const r = await HttpClient.getInstance().post<LoginResult>('/api/v1/auth/one-click-login', { providerToken })
    if (r.ok) {
      HttpClient.getInstance().setToken(r.value.token)
    }
    return r
  }

  async logout(): Promise<Result<void>> {
    await HttpClient.getInstance().post<void>('/api/v1/auth/logout', {})
    HttpClient.getInstance().clearToken()
    return { ok: true, value: undefined as void }
  }
}
