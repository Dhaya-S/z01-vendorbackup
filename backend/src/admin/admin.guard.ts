import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import * as jwt from 'jsonwebtoken';

@Injectable()
export class AdminGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest();
    const authHeader = request.headers['authorization'];

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new UnauthorizedException('No admin token provided');
    }

    const token = authHeader.split(' ')[1];

    try {
      const secret =
        process.env.ADMIN_JWT_SECRET || 'z01_admin_super_secret_2024';
      const payload = jwt.verify(token, secret) as any;

      if (payload.role !== 'admin') {
        throw new UnauthorizedException('Access denied: admin role required');
      }

      request.admin = payload;
      return true;
    } catch (err) {
      throw new UnauthorizedException('Invalid or expired admin token');
    }
  }
}
