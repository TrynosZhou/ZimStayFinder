import {
  Entity,
  PrimaryColumn,
  Column,
  CreateDateColumn,
  Index,
} from 'typeorm';

/** Audit trail for featured listing Stripe Checkout payments. */
@Entity('featured_payments')
export class FeaturedPayment {
  @PrimaryColumn('uuid')
  id!: string;

  @Index()
  @Column('uuid')
  listingId!: string;

  @Index()
  @Column('uuid')
  ownerId!: string;

  @Column({ default: '30' })
  packageId!: string;

  @Column({ type: 'int' })
  days!: number;

  @Column({ type: 'int' })
  amountCents!: number;

  @Column({ default: 'usd' })
  currency!: string;

  /** pending | paid | failed | expired */
  @Column({ default: 'pending' })
  status!: string;

  @Column({ type: 'varchar', length: 255, nullable: true })
  stripeSessionId!: string | null;

  @Column({ type: 'varchar', length: 255, nullable: true })
  stripePaymentIntentId!: string | null;

  @CreateDateColumn()
  createdAt!: Date;

  @Column({ type: 'timestamptz', nullable: true })
  paidAt!: Date | null;
}
