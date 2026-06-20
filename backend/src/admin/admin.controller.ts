import {
  Controller,
  Get,
  Post,
  Put,
  Body,
  Param,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import { AdminService } from './admin.service';
import { AdminGuard } from './admin.guard';
import { R2Service } from '../upload/r2.service';

@Controller('admin')
export class AdminController {
  constructor(
    private readonly adminService: AdminService,
    private readonly r2Service: R2Service,
  ) {}

  // ─────────────────────────────────────────────
  // AUTH (no guard)
  // ─────────────────────────────────────────────
  @Post('login')
  @HttpCode(HttpStatus.OK)
  async login(@Body() body: { email: string; password: string }) {
    return this.adminService.adminLogin(body.email, body.password);
  }

  // ─────────────────────────────────────────────
  // STATS
  // ─────────────────────────────────────────────
  @Get('stats')
  @UseGuards(AdminGuard)
  async getStats() {
    return this.adminService.getDashboardStats();
  }

  // ─────────────────────────────────────────────
  // VENDORS
  // ─────────────────────────────────────────────
  @Get('vendors')
  @UseGuards(AdminGuard)
  async getVendors(
    @Query('status') status?: string,
    @Query('search') search?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllVendors(
      status,
      search,
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  @Get('vendors/:id')
  @UseGuards(AdminGuard)
  async getVendor(@Param('id') id: string) {
    return this.adminService.getVendorById(id);
  }

  @Put('vendors/:id/approve')
  @UseGuards(AdminGuard)
  async approveVendor(@Param('id') id: string) {
    return this.adminService.approveVendor(id);
  }

  @Put('vendors/:id/reject')
  @UseGuards(AdminGuard)
  async rejectVendor(
    @Param('id') id: string,
    @Body() body: { reason: string },
  ) {
    return this.adminService.rejectVendor(id, body.reason);
  }

  // ─────────────────────────────────────────────
  // LISTINGS
  // ─────────────────────────────────────────────
  @Get('listings')
  @UseGuards(AdminGuard)
  async getListings(
    @Query('category') category?: string,
    @Query('vendor_id') vendorId?: string,
    @Query('search') search?: string,
    @Query('status') status?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllListings(
      category,
      vendorId,
      search,
      status,
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  // ─────────────────────────────────────────────
  // BOOKINGS
  // ─────────────────────────────────────────────
  @Get('bookings')
  @UseGuards(AdminGuard)
  async getBookings(
    @Query('status') status?: string,
    @Query('from') from?: string,
    @Query('to') to?: string,
    @Query('search') search?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllBookings(
      status,
      from,
      to,
      search,
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  // ─────────────────────────────────────────────
  // USERS
  // ─────────────────────────────────────────────
  @Get('users')
  @UseGuards(AdminGuard)
  async getUsers(
    @Query('search') search?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllUsers(
      search,
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  // ─────────────────────────────────────────────
  // REVIEWS
  // ─────────────────────────────────────────────
  @Get('reviews')
  @UseGuards(AdminGuard)
  async getReviews(
    @Query('rating') rating?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllReviews(
      rating ? parseInt(rating) : undefined,
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  // ─────────────────────────────────────────────
  // ISSUES
  // ─────────────────────────────────────────────
  @Get('issues')
  @UseGuards(AdminGuard)
  async getIssues(
    @Query('status') status?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllIssues(
      status,
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  @Get('listing-reports')
  @UseGuards(AdminGuard)
  async getListingReports(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.adminService.getAllListingReports(
      page ? parseInt(page) : 1,
      limit ? parseInt(limit) : 20,
    );
  }

  // ─────────────────────────────────────────────
  // ANALYTICS
  // ─────────────────────────────────────────────
  @Get('analytics/revenue')
  @UseGuards(AdminGuard)
  async getRevenueAnalytics() {
    return this.adminService.getRevenueAnalytics();
  }

  @Get('analytics/bookings')
  @UseGuards(AdminGuard)
  async getBookingAnalytics() {
    return this.adminService.getBookingAnalytics();
  }

  @Get('analytics/top-vendors')
  @UseGuards(AdminGuard)
  async getTopVendors() {
    return this.adminService.getTopVendors();
  }

  @Get('analytics/growth')
  @UseGuards(AdminGuard)
  async getGrowthAnalytics() {
    return this.adminService.getGrowthAnalytics();
  }

  // ─────────────────────────────────────────────
  // SIGNED DOC URL (private R2 docs)
  // ─────────────────────────────────────────────
  @Get('doc-url')
  @UseGuards(AdminGuard)
  async getDocUrl(@Query('key') key: string) {
    const url = await this.r2Service.getDownloadUrl(key);
    return { url };
  }
}
