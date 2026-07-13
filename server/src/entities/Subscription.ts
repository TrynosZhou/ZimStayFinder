import {
  Entity,
  PrimaryColumn,
  Column,
  CreateDateColumn,
  UpdateDateColumn,
  Index,
} from 'typeorm';

@Entity('subscription_plans')
export class SubscriptionPlan {
  @PrimaryColumn()
  id!: string;

  @Column()
  name!: string;

  @Column({ type: 'text', default: '' })
  description!: string;

  @Column({ type: 'int', default: 0 })
  maxListings!: number;

  @Column({ default: false })
  analyticsAccess!: boolean;

  @Column({ default: false })
  prioritySupport!: boolean;

  @Column({ type: 'int', default: 0 })
  priceCentsMonthly!: number;

  /** Optional Stripe Price id; empty → Checkout uses price_data. */
  @Column({ type: 'varchar', length: 64, nullable: true })
  stripePriceId!: string | null;
}

@Entity('subscriptions')
export class Subscription {
  @PrimaryColumn('uuid')
  id!: string;

  @Index({ unique: true })
  @Column('uuid')
  userId!: string;

  @Column()
  planId!: string;

  /** active | canceled | past_due | trialing | incomplete */
  @Column({ default: 'active' })
  status!: string;

  @Column({ type: 'varchar', length: 255, nullable: true })
  stripeCustomerId!: string | null;

  @Column({ type: 'varchar', length: 255, nullable: true })
  stripeSubscriptionId!: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  currentPeriodEnd!: Date | null;

  @Column({ type: 'timestamptz', nullable: true })
  canceledAt!: Date | null;

  @CreateDateColumn()
  createdAt!: Date;

  @UpdateDateColumn()
  updatedAt!: Date;
}
