import { Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { AdminController } from './admin.controller';
import { AdminService } from './admin.service';
import { AdminGuard } from './admin.guard';
import { DatabaseModule } from '../database/database.module';
import { R2Service } from '../upload/r2.service';

@Module({
  imports: [
    DatabaseModule,
    JwtModule.register({
      secret: process.env.ADMIN_JWT_SECRET || 'z01_admin_super_secret_2024',
      signOptions: { expiresIn: '7d' },
    }),
  ],
  controllers: [AdminController],
  providers: [AdminService, AdminGuard, R2Service],
  exports: [AdminService],
})
export class AdminModule {}
